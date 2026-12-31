class_name VoxelTerrainMesher
extends RefCounted
## Greedy mesher for the macro-voxel ground (VoxelTerrainField). One mesh per 64 m tile, in the vertex layout of
## the native voxel mesher (COLOR.rgb = shade with baked AO, UV.x = material byte on tops, UV.y = surface kind; voxel_terrain.gdshader), so
## `voxel.gdshader` draws it unchanged.
##
## Top faces merge into rectangles of equal height, shade and corner AO; risers merge along straight runs and are
## split into bands (turf edge, earth, 0.5 m rock strata) so a bank reads as built, not extruded.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const AO_LEVEL: Array[float] = [0.52, 0.70, 0.86, 1.0]
const TONE := 0.85               # terrain albedo scale: flats face the sun and sky squarely, so they need a darker base
const KIND_STONE := 2.0
const KIND_SOIL := 6.0
const KIND_MUD := 9.0
const KIND_GRASS := 10.0

## sRGB hex ramps, light to dark (STYLE_RULES J1: jitter goes darker only). Greens follow VoxelPalette "grass".
const RAMPS := {
	F.Mat.MEADOW: ["#5f7c31", "#59752f", "#536e2c", "#4d672a"],
	F.Mat.LUSH: ["#527a30", "#4c722d", "#466a2a", "#406227"],
	F.Mat.DRY: ["#7c8a38", "#748235", "#6c7a32", "#64722f"],
	F.Mat.FOREST: ["#4c5626", "#465022", "#40481f", "#3a421c"],
	F.Mat.DIRT: ["#8a6a44", "#836440", "#7d5f3c", "#775a38"],
	F.Mat.RUT: ["#7d5e3b", "#775a38", "#725535", "#6c5032"],
	F.Mat.VERGE: ["#6e7c36", "#687632", "#62702f", "#5c6a2c"],
	# Setts, flags and kerb: one tone each; the shade slot is a state the terrain shader draws (wheel line, moss, soot).
	F.Mat.COBBLE: ["#9a8a76", "#9a8a76", "#9a8a76", "#9a8a76"],
	F.Mat.COBBLE_Z: ["#9a8a76", "#9a8a76", "#9a8a76", "#9a8a76"],
	F.Mat.KERB: ["#8c877c", "#8c877c", "#8c877c", "#8c877c"],
	F.Mat.FLAG: ["#8a867c", "#8a867c", "#8a867c", "#8a867c"],
	F.Mat.GRAVEL: ["#96918a", "#8e8a82", "#7a7670", "#68645e"],
	F.Mat.SAND: ["#c2a86c", "#b8a066", "#b39a60", "#a89058"],
	F.Mat.SILT: ["#5a5440", "#524c3a", "#4a4434", "#423c2e"],
	F.Mat.ROCK: ["#94826a", "#8c7a64", "#807870", "#7c6a54"],
	F.Mat.SCREE: ["#a29c92", "#94826a", "#8c7a64", "#807870"],
	F.Mat.SOIL: ["#56402a", "#503a26", "#4a3420", "#3e2c1a"],
	F.Mat.STUBBLE: ["#b0903e", "#a88a3a", "#a08236", "#9c7c34"],
	F.Mat.MUD: ["#564a38", "#4a4030", "#443a2c", "#3e3628"],
	F.Mat.YARD: ["#96774f", "#8c6e48", "#836440", "#7a5c3a"],
	F.Mat.MOSS: ["#567a2e", "#4a6a28", "#44622a", "#3c5a22"],
	# Wet rock by the falls: slate darkened by spray, a dark moss, and the black-green of the water's edge.
	F.Mat.WET: ["#46443f", "#3a3935", "#33402a", "#232724"],
}
const STRATA: Array[String] = ["#94826a", "#8c7a64", "#7c6a54", "#857460", "#807870", "#746452"]
const EARTH: Array[String] = ["#7a5533", "#6b4a2b", "#5c3f24"]
const WET_STRATA: Array[String] = ["#3c3a35", "#32302c", "#393731", "#2b2a26", "#2f3428"]

static var _top := PackedColorArray()      # op_lint: static ok, filled on the main thread before a world's first tile
static var _strata := PackedColorArray()      # op_lint: static ok, filled on the main thread before a world's first tile
static var _earth := PackedColorArray()      # op_lint: static ok, filled on the main thread before a world's first tile
static var _kind := PackedFloat32Array()      # op_lint: static ok, filled on the main thread before a world's first tile
static var _class := PackedByteArray()      # 0 turf, 1 earth, 2 rock, 3 wet rock      # op_lint: static ok, filled on the main thread before a world's first tile
static var _wet := PackedColorArray()      # op_lint: static ok, filled on the main thread before a world's first tile


static func ensure_tables() -> void:
	if not _top.is_empty():
		return
	var top := PackedColorArray()
	top.resize(256)
	var kind := PackedFloat32Array()
	kind.resize(64)
	var cls := PackedByteArray()
	cls.resize(64)
	for m: int in RAMPS:
		var ramp: Array = RAMPS[m]
		for s in 4:
			top[m * 4 + s] = Color(String(ramp[s])).srgb_to_linear() * Color(TONE, TONE, TONE, 1.0)
		var k := KIND_GRASS
		var c := 0
		if m == F.Mat.DIRT or m == F.Mat.RUT or m == F.Mat.SOIL or m == F.Mat.YARD or m == F.Mat.SAND or m == F.Mat.SILT:
			k = KIND_SOIL
			c = 1
		elif m == F.Mat.MUD:
			k = KIND_MUD
			c = 1
		elif m == F.Mat.COBBLE or m == F.Mat.COBBLE_Z or m == F.Mat.KERB or m == F.Mat.FLAG or m == F.Mat.GRAVEL or m == F.Mat.ROCK or m == F.Mat.SCREE:
			k = KIND_STONE
			c = 2
		elif m == F.Mat.WET:
			k = KIND_STONE
			c = 3
		kind[m] = k
		cls[m] = c
	var st := PackedColorArray()
	for hx in STRATA:
		st.append(Color(hx).srgb_to_linear() * Color(0.8, 0.8, 0.8, 1.0))
	var ea := PackedColorArray()
	for hx in EARTH:
		ea.append(Color(hx).srgb_to_linear() * Color(0.8, 0.8, 0.8, 1.0))
	var wt := PackedColorArray()
	for hx in WET_STRATA:
		wt.append(Color(hx).srgb_to_linear() * Color(0.8, 0.8, 0.8, 1.0))
	_wet = wt
	_strata = st
	_earth = ea
	_kind = kind
	_class = cls
	_top = top


static func top_color(mat_byte: int) -> Color:
	ensure_tables()
	return _top[mat_byte]


class _Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, c0: Color, c1: Color, c2: Color, c3: Color, kind: float, flip: bool, mat_byte := 0) -> void:
		var b := v.size()
		v.push_back(p0)
		v.push_back(p1)
		v.push_back(p2)
		v.push_back(p3)
		n.push_back(nrm)
		n.push_back(nrm)
		n.push_back(nrm)
		n.push_back(nrm)
		c.push_back(c0)
		c.push_back(c1)
		c.push_back(c2)
		c.push_back(c3)
		var t := Vector2(float(mat_byte), kind)
		uv.push_back(t)
		uv.push_back(t)
		uv.push_back(t)
		uv.push_back(t)
		if flip:
			idx.push_back(b + 1)
			idx.push_back(b + 2)
			idx.push_back(b + 3)
			idx.push_back(b + 1)
			idx.push_back(b + 3)
			idx.push_back(b)
		else:
			idx.push_back(b)
			idx.push_back(b + 1)
			idx.push_back(b + 2)
			idx.push_back(b)
			idx.push_back(b + 2)
			idx.push_back(b + 3)

	func arrays() -> Array:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = idx
		return a


## Heights (units) of tile `t` with a 1-cell apron from the neighbour tiles, (TILE + 2)^2 row-major.
static func _padded_heights(field: F, t: int) -> PackedInt32Array:
	const T := F.TILE
	const W := T + 2
	var gi0 := posmod(t, F.TILES) * T
	var gj0 := int(t / float(F.TILES)) * T
	var hh := PackedInt32Array()
	hh.resize(W * W)
	var own_h: PackedInt32Array = field.tiles_h[t]
	for j in W:
		var row := j * W
		if j >= 1 and j <= T:
			var orow := (j - 1) * T
			hh[row] = field.cell_h(gi0 - 1, gj0 + j - 1)
			for i in T:
				hh[row + 1 + i] = own_h[orow + i]
			hh[row + W - 1] = field.cell_h(gi0 + T, gj0 + j - 1)
		else:
			for i in W:
				hh[row + i] = field.cell_h(gi0 + i - 1, gj0 + j - 1)
	return hh


## TILE x TILE flags of tile `t`: 1 where build_tile draws the cell as a sloped road grade (no riser to a graded
## neighbour), 0 where it is a stepped top. For tests and probes; build_tile computes the same in place.
static func road_grade_flags(field: F, t: int) -> PackedByteArray:
	const T := F.TILE
	const W := T + 2
	var sm: PackedByteArray = _road_grade(field, posmod(t, F.TILES) * T, int(t / float(F.TILES)) * T, _padded_heights(field, t))[0]
	var out := PackedByteArray()
	out.resize(T * T)
	for j in T:
		for i in T:
			out[j * T + i] = sm[(j + 1) * W + i + 1]
	return out


## Mesh arrays for tile `t` (index tj * TILES + ti) in world space. Call ensure_tables() on the main thread first.
## The region's kernel does it where it is there (the same arrays, test_region_pages); a tile of the bend is seconds of script.
static func build_tile(field: F, t: int) -> Array:
	if not field.tiles_r.is_empty() and ClassDB.class_exists(&"RegionKernel") and ClassDB.class_has_method(&"RegionKernel", &"bend_nodes"):
		var d := field.kernel_dict()
		var lip_v: Variant = field.get(&"lip")
		if lip_v is PackedFloat64Array:
			d["lip"] = lip_v
		return (ClassDB.class_call_static(&"RegionKernel", &"mesh_tiles", d, {"top": _top, "strata": _strata, "earth": _earth, "wet": _wet, "kind": _kind, "cls": _class},
			PackedInt32Array([t])) as Array)[0]
	return build_tile_gd(field, t)


static func build_tile_gd(field: F, t: int) -> Array:
	const T := F.TILE
	const W := T + 2
	var ti := posmod(t, F.TILES)
	var tj := int(t / float(F.TILES))
	var gi0 := ti * T
	var gj0 := tj * T
	var hh := _padded_heights(field, t)
	var own_m: PackedByteArray = field.tiles_m[t]
	var buf := _Buf.new()
	var x_org := float(gi0) * F.CELL + field.x0
	var z_org := float(gj0) * F.CELL + field.z0
	var cs := F.CELL
	# Road grade: cells on a road bed whose window holds a 0.25 m step get their own sloped top (corner heights
	# averaged over the road cells round each corner), so a road climbs as a ramp instead of a stair.
	var grade := _road_grade(field, gi0, gj0, hh)
	var sm: PackedByteArray = grade[0]
	var ch: PackedFloat32Array = grade[1]
	var rc := PackedByteArray()
	if not field.bends.is_empty() and not field.tiles_r.is_empty():
		var bend := _bend_cells(field, gi0, gj0, hh, sm, ch)
		sm = bend[0]
		ch = bend[1]
		rc = bend[2]
		hh = bend[3]
	# Grass over the lip (region pages only: RegionPageField.lip; Belorgard's field has none and meshes as before).
	var lp := PackedFloat64Array()
	var lip_v: Variant = field.get(&"lip")
	if lip_v is PackedFloat64Array and (lip_v as PackedFloat64Array).size() == 5:
		lp = lip_v

	# ---- top faces: key = height, material byte, corner AO.
	var keys := PackedInt64Array()
	keys.resize(T * T)
	for j in T:
		var r := (j + 1) * W + 1
		for i in T:
			var p := r + i
			var c := hh[p]
			var ao := 255
			var w := hh[p - 1] > c
			var e := hh[p + 1] > c
			var nn := hh[p - W] > c
			var s := hh[p + W] > c
			var nw := hh[p - W - 1] > c
			var ne := hh[p - W + 1] > c
			var sw := hh[p + W - 1] > c
			var se := hh[p + W + 1] > c
			if w or e or nn or s or nw or ne or sw or se:
				var a0 := 0 if (w and nn) else 3 - int(w) - int(nn) - int(nw)
				var a1 := 0 if (e and nn) else 3 - int(e) - int(nn) - int(ne)
				var a2 := 0 if (w and s) else 3 - int(w) - int(s) - int(sw)
				var a3 := 0 if (e and s) else 3 - int(e) - int(s) - int(se)
				ao = a0 | (a1 << 2) | (a2 << 4) | (a3 << 6)
			keys[j * T + i] = ((c + 4096) << 16) | (int(own_m[j * T + i]) << 8) | ao
	var done := PackedByteArray()
	done.resize(T * T)
	if not rc.is_empty():
		_emit_bends(buf, field, gi0, gj0, own_m, sm, ch, rc, done, x_org, z_org)
	for j in T:
		for i in T:
			if sm[(j + 1) * W + i + 1] != 0:
				done[j * T + i] = 1
				_emit_graded(buf, i, j, ch, hh[(j + 1) * W + i + 1], int(own_m[j * T + i]), hh, sm, x_org, z_org, not lp.is_empty(), field, gi0, gj0)
	var up := Vector3.UP
	for j in T:
		for i in T:
			var k0 := j * T + i
			if done[k0] != 0:
				continue
			var key := keys[k0]
			var wd := 1
			while i + wd < T and done[k0 + wd] == 0 and keys[k0 + wd] == key:
				wd += 1
			var dp := 1
			while j + dp < T:
				var rr := (j + dp) * T + i
				var ok := true
				for q in wd:
					if done[rr + q] != 0 or keys[rr + q] != key:
						ok = false
						break
				if not ok:
					break
				dp += 1
			for dj in dp:
				var rr2 := (j + dj) * T + i
				for q in wd:
					done[rr2 + q] = 1
			var mb := int((key >> 8) & 255)
			var ao2 := int(key & 255)
			var y := float(int(key >> 16) - 4096) * cs
			var col := _top[mb]
			var x0 := x_org + float(i) * cs
			var x1 := x0 + float(wd) * cs
			var z0 := z_org + float(j) * cs
			var z1 := z0 + float(dp) * cs
			var kd := _kind[mb >> 2]
			if ao2 == 255:
				buf.quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), up, col, col, col, col, kd, false, mb)
			else:
				var l0 := AO_LEVEL[ao2 & 3]
				var l1 := AO_LEVEL[(ao2 >> 2) & 3]
				var l2 := AO_LEVEL[(ao2 >> 4) & 3]
				var l3 := AO_LEVEL[(ao2 >> 6) & 3]
				buf.quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), up,
					Color(col.r * l0, col.g * l0, col.b * l0, 1.0), Color(col.r * l1, col.g * l1, col.b * l1, 1.0),
					Color(col.r * l3, col.g * l3, col.b * l3, 1.0), Color(col.r * l2, col.g * l2, col.b * l2, 1.0),
					kd, l0 + l3 < l1 + l2, mb)

	# ---- risers, four directions, merged along straight runs.
	# dir: 0 west (-x), 1 east (+x), 2 north (-z), 3 south (+z)
	for dir in 4:
		var along_x := dir >= 2          # run direction: z for west/east faces, x for north/south
		var nb := -1 if dir == 0 else (1 if dir == 1 else (-W if dir == 2 else W))
		for a in T:                       # the fixed coordinate (i for W/E, j for N/S)
			var run_start := -1
			var run_c := 0
			var run_n := 0
			var run_cls := 0
			var run_mb := 0
			var run_dr := 1
			for b in T + 1:
				var c := 0
				var nh := 0
				var cls := 0
				var mb := 0
				var dr := 1
				var has := false
				if b < T:
					var i := b if along_x else a
					var j := a if along_x else b
					var p := (j + 1) * W + (i + 1)
					c = hh[p]
					nh = hh[p + nb]
					if nh < c and sm[p] == 0 and sm[p + nb] == 0:
						has = true
						mb = int(own_m[j * T + i])
						cls = _class[mb >> 2]
						if cls == 0 and not lp.is_empty():
							dr = lip_drape(lp, x_org + (float(i) + 0.5) * cs, z_org + (float(j) + 0.5) * cs)
				if run_start >= 0 and (not has or c != run_c or nh != run_n or cls != run_cls or ((cls == 0 or (not lp.is_empty() and (cls == 1 or (cls == 2 and c - nh <= 4)))) and (mb != run_mb or dr != run_dr))):
					_emit_riser(buf, dir, a, run_start, b, run_c, run_n, run_cls, run_mb, x_org, z_org, run_dr, not lp.is_empty())
					run_start = -1
				if has and run_start < 0:
					run_start = b
					run_c = c
					run_n = nh
					run_cls = cls
					run_mb = mb
					run_dr = dr
	return buf.arrays()


## How many 0.25 m cells of turf hang over a turf step's lip at (x, z), the riser's upper cell (region pages only;
## `lp` is RegionPageField.lip: near, far, noise scale, share, seed). 1 is Belorgard's lip, one voxel of grass over a
## course of earth: on a 0.5 m terrace that is the long dark band along every contour. Away from Belorgard's border,
## eased in from `near` to `far` m, patches of a few metres let the grass hang down 2 cells (a 0.5 m step all turf)
## or 3 (a tuft over a taller one). The kernel's `lip_drape` (gdx/src/region/region_kernel.cpp) is this, bit for bit.
static func lip_drape(lp: PackedFloat64Array, x: float, z: float) -> int:
	var bdx := maxf(absf(x) - 256.0, 0.0)
	var bdz := maxf(absf(z) - 256.0, 0.0)
	var tf := F._sstep(lp[0], lp[1], sqrt(bdx * bdx + bdz * bdz))
	if tf <= 0.0:
		return 1
	var n := ValleyLandscapeBuilder._vnoise(x * lp[2] + 3.1, z * lp[2] - 8.3, int(lp[4]))
	if n < lp[3] * tf * 0.35:
		return 3
	if n < lp[3] * tf:
		return 2
	return 1


static func _emit_riser(buf: _Buf, dir: int, a: int, b0: int, b1: int, c: int, nh: int, cls: int, mb: int, x_org: float, z_org: float, drape := 1, land := false) -> void:
	var cs := F.CELL
	var top_col := _top[mb]
	# Region pages (`land`): a step of one or two cells in turf or soil (one in bare rock) is the ground itself bending (kind + 0.25, the
	# shader rounds it), in the colour of its own top, not a dark lip over earth: every contour was a row of dark teeth.
	var soft := land and (c - nh <= 2 if cls <= 1 else cls == 2 and c - nh <= 4)
	var y_hi := c
	var first := true
	while y_hi > nh:
		var y_lo := nh
		var col: Color
		var kind := KIND_SOIL
		if soft:
			col = top_col
			kind = _kind[mb >> 2] + 0.25
		elif cls == 0 and first:
			# Turf edge: one voxel of darker grass at the lip (`drape` voxels on a region page, `lip_drape`).
			y_lo = maxi(nh, c - drape)
			col = Color(top_col.r * 0.74, top_col.g * 0.74, top_col.b * 0.74, 1.0)
			kind = KIND_GRASS
		elif cls == 3:
			# Wet rock: dark courses on the same absolute 0.5 m bands.
			var band3 := int(floor(float(y_hi - 1) / 2.0))
			y_lo = maxi(nh, band3 * 2)
			col = _wet[posmod(band3 * 3 + (band3 >> 1), _wet.size())]
			kind = KIND_STONE
		elif cls == 2 or c - nh >= 4:
			# Rock strata: 0.5 m bands on absolute levels, so the lines run true across a whole face.
			var band := int(floor(float(y_hi - 1) / 2.0))
			y_lo = maxi(nh, band * 2)
			col = _strata[posmod(band * 5 + (band >> 2), _strata.size())]
			kind = KIND_STONE
		else:
			var band2 := int(floor(float(y_hi - 1) / 2.0))
			y_lo = maxi(nh, band2 * 2)
			col = _earth[posmod(band2, _earth.size())]
		var um := mb if land and (soft or (cls == 0 and first)) else 0
		first = false
		var lo_col := col
		if y_lo == nh:
			var foot := 0.88 if soft else 0.70                              # contact shade at the foot
			lo_col = Color(col.r * foot, col.g * foot, col.b * foot, 1.0)
		var yt := float(y_hi) * cs
		var yb := float(y_lo) * cs
		match dir:
			0:
				var x := x_org + float(a) * cs
				var za := z_org + float(b0) * cs
				var zb := z_org + float(b1) * cs
				buf.quad(Vector3(x, yt, za), Vector3(x, yt, zb), Vector3(x, yb, zb), Vector3(x, yb, za), Vector3.LEFT, col, col, lo_col, lo_col, kind, false, um)
			1:
				var x2 := x_org + float(a + 1) * cs
				var za2 := z_org + float(b0) * cs
				var zb2 := z_org + float(b1) * cs
				buf.quad(Vector3(x2, yt, zb2), Vector3(x2, yt, za2), Vector3(x2, yb, za2), Vector3(x2, yb, zb2), Vector3.RIGHT, col, col, lo_col, lo_col, kind, false, um)
			2:
				var z := z_org + float(a) * cs
				var xa := x_org + float(b0) * cs
				var xb := x_org + float(b1) * cs
				buf.quad(Vector3(xb, yt, z), Vector3(xa, yt, z), Vector3(xa, yb, z), Vector3(xb, yb, z), Vector3.FORWARD, col, col, lo_col, lo_col, kind, false, um)
			3:
				var z2 := z_org + float(a + 1) * cs
				var xa2 := x_org + float(b0) * cs
				var xb2 := x_org + float(b1) * cs
				buf.quad(Vector3(xa2, yt, z2), Vector3(xb2, yt, z2), Vector3(xb2, yb, z2), Vector3(xa2, yb, z2), Vector3.BACK, col, col, lo_col, lo_col, kind, false, um)
		y_hi = y_lo


const GRADE_R := 6                # half window (cells) of the road grade: a 0.25 m step spreads over 3 m
## How far (0.25 m steps) a road cell may lie off the averaged grade and still be drawn on it. At one step, the steep bends
## of the barrow road left single cells standing out of the ramp as loose dark cubes.
const GRADE_TOLERANCE := 3.0


## [smooth flags on the padded W x W cell grid, corner heights (units) on the (W + 1)^2 corner grid]. Corner k
## of the padded grid is the low corner of padded cell k. A cell is smooth when it is road, every corner is within
## GRADE_TOLERANCE steps of its own height and at least one corner differs from it (flat road stays in the greedy mesh).
static func _road_grade(field: F, gi0: int, gj0: int, hh: PackedInt32Array) -> Array:
	const T := F.TILE
	const W := T + 2
	const R := GRADE_R
	var sm := PackedByteArray()
	sm.resize(W * W)
	var ch := PackedFloat32Array()
	var tr: PackedByteArray = field.tiles_r[(gj0 >> 8) * F.TILES + (gi0 >> 8)] if not field.tiles_r.is_empty() else PackedByteArray()
	if tr.is_empty():
		return [sm, ch]
	# Cheap exit: no road cell within reach of this tile.
	var any := false
	for k in tr.size():
		if tr[k] == F.LIES_WAY:
			any = true
			break
	if not any:
		# The one-cell ring round the tile (its cells' flags decide which risers this tile skips).
		for k in range(-1, T + 1):
			if field.cell_r(gi0 + k, gj0 - 1) == F.LIES_WAY or field.cell_r(gi0 + k, gj0 + T) == F.LIES_WAY or field.cell_r(gi0 - 1, gj0 + k) == F.LIES_WAY or field.cell_r(gi0 + T, gj0 + k) == F.LIES_WAY:
				any = true
				break
		if not any:
			return [sm, ch]
	# Padded heights and flags: cells gi0 - R - 1 .. gi0 + T + R.
	var P := T + 2 * R + 2
	var o_i := gi0 - R - 1
	var o_j := gj0 - R - 1
	var sh := PackedFloat32Array()
	var sf := PackedInt32Array()
	sh.resize((P + 1) * (P + 1))
	sf.resize((P + 1) * (P + 1))
	for j in P:
		var rs := 0.0
		var rf := 0
		for i in P:
			var gi := o_i + i
			var gj := o_j + j
			if gi >= gi0 and gi < gi0 + T and gj >= gj0 and gj < gj0 + T:
				if tr[(gj - gj0) * T + (gi - gi0)] == F.LIES_WAY:
					rs += float(field.cell_h(gi, gj))
					rf += 1
			elif field.cell_r(gi, gj) == F.LIES_WAY:
				rs += float(field.cell_h(gi, gj))
				rf += 1
			sh[(j + 1) * (P + 1) + i + 1] = sh[j * (P + 1) + i + 1] + rs
			sf[(j + 1) * (P + 1) + i + 1] = sf[j * (P + 1) + i + 1] + rf
	# Corner heights on the padded W grid: corner k (0..W) sits at global gi0 - 1 + k; its window is the cells
	# gi0 - 1 + k - R .. gi0 - 1 + k + R - 1, which are padded indices k .. k + 2R - 1.
	ch.resize((W + 1) * (W + 1))
	var cw := W + 1
	for cj in cw:
		for ci in cw:
			var a0 := cj * (P + 1) + ci
			var a1 := cj * (P + 1) + ci + 2 * R
			var b0 := (cj + 2 * R) * (P + 1) + ci
			var b1 := (cj + 2 * R) * (P + 1) + ci + 2 * R
			var n := sf[b1] - sf[a1] - sf[b0] + sf[a0]
			ch[cj * cw + ci] = (sh[b1] - sh[a1] - sh[b0] + sh[a0]) / float(n) if n > 0 else NAN
	for j in W:
		for i in W:
			var gi := gi0 - 1 + i
			var gj := gj0 - 1 + j
			if field.cell_r(gi, gj) != F.LIES_WAY:
				continue
			var c := float(hh[j * W + i])
			var ok := true
			var differs := false
			for q: int in [j * cw + i, j * cw + i + 1, (j + 1) * cw + i, (j + 1) * cw + i + 1]:
				var v := ch[q]
				if is_nan(v) or absf(v - c) > GRADE_TOLERANCE:
					ok = false
					break
				if absf(v - c) > 0.02:
					differs = true
			if ok and differs:
				sm[j * W + i] = 1
	return [sm, ch]


const PIN := 1.0                         # units: how far a corner of the bend goes to meet ground that stands


## Natural cells on the field's bend (VoxelTerrainField.bend_nodes): `sm` 2 and their corners in `ch`; a corner a graded road cell
## touches keeps the road's height, so the two surfaces meet. [sm, ch, corners a road touches].
static func _bend_cells(field: F, gi0: int, gj0: int, hh: PackedInt32Array, sm: PackedByteArray, ch: PackedFloat32Array) -> Array:
	const W := F.TILE + 2
	const cw := W + 1
	var road := not ch.is_empty()
	if not road:
		ch.resize(cw * cw)
	var rc := PackedByteArray()
	rc.resize(cw * cw)
	var used := PackedByteArray()          # corners the bend draws; 2: held where they are
	used.resize(cw * cw)
	if road:
		for j in W:
			for i in W:
				if sm[j * W + i] == 1:
					for q: int in [j * cw + i, j * cw + i + 1, (j + 1) * cw + i, (j + 1) * cw + i + 1]:
						rc[q] = 1
	var any := false
	for j in W:
		for i in W:
			var ci := gi0 - 1 + i
			var cj := gj0 - 1 + j
			if sm[j * W + i] != 0 or not field.cell_bends(ci, cj):
				continue
			var hang := field.hang_at(ci, cj)
			if hang != F.NO_HANG:
				hh[j * W + i] = hang           # over the edge: the crag's own blocks
				continue
			var c := float(hh[j * W + i])
			var y: Array[float] = [field.bend_at(ci, cj), field.bend_at(ci + 1, cj), field.bend_at(ci, cj + 1), field.bend_at(ci + 1, cj + 1)]
			if not y.any(func(v: float) -> bool: return absf(v - c) > 0.0005):
				continue                       # level ground stays in the greedy mesh
			sm[j * W + i] = 2
			any = true
			var qs: Array[int] = [j * cw + i, j * cw + i + 1, (j + 1) * cw + i, (j + 1) * cw + i + 1]
			for k in 4:
				if rc[qs[k]] == 0:
					ch[qs[k]] = y[k]
					used[qs[k]] = 1
	# Where the bend ends at ground that stands (a pad's lawn, a crag), a corner within PIN of the standing top takes its height:
	# a hand's breadth between the two was a dark slit in the grass. First the tops the bend meets as it is: they stay met.
	for pass_n in 2:
		if not any:
			break
		for j in W:
			for i in W:
				if sm[j * W + i] != 0:
					continue
				var top := float(hh[j * W + i])
				for q2: int in [j * cw + i, j * cw + i + 1, (j + 1) * cw + i, (j + 1) * cw + i + 1]:
					if used[q2] != 1:
						continue
					var d := absf(ch[q2] - top)
					if pass_n == 0:
						if d <= 0.0005:
							used[q2] = 2
					elif d <= PIN:
						used[q2] = 2
						ch[q2] = top
						rc[q2] = 1
	return [sm, ch, rc if any else PackedByteArray(), hh]


static func _bend_node_normal(field: F, a: int, b: int) -> Vector3:
	var bn := field.bends
	var k := (b + 2) * F.BN + a + 2
	var c := bn[k]
	if is_nan(c):
		return Vector3.UP
	var g: Array[float] = [0.0, 0.0]
	for ax in 2:
		var o := 1 if ax == 0 else F.BN
		var p := bn[k - o]
		var q := bn[k + o]
		var m := 2
		if is_nan(p):
			p = c
			m -= 1
		if is_nan(q):
			q = c
			m -= 1
		g[ax] = (q - p) / float(m * F.BL) if m > 0 else 0.0
	return Vector3(-g[0], 1.0, -g[1]).normalized()


static func _bend_normal(field: F, cx: int, cz: int) -> Vector3:
	var a := int(floor(float(cx) / float(F.BL)))
	var b := int(floor(float(cz) / float(F.BL)))
	var fx := float(cx - a * F.BL) / float(F.BL)
	var fz := float(cz - b * F.BL) / float(F.BL)
	return _bend_node_normal(field, a, b).lerp(_bend_node_normal(field, a + 1, b), fx).lerp(
		_bend_node_normal(field, a, b + 1).lerp(_bend_node_normal(field, a + 1, b + 1), fx), fz).normalized()


## Whether the tile's cell (i, j) of material byte `mb` lies on the bend and is not drawn yet.
static func _bend_free(sm: PackedByteArray, done: PackedByteArray, own_m: PackedByteArray, i: int, j: int, mb: int) -> bool:
	return sm[(j + 1) * (F.TILE + 2) + i + 1] == 2 and done[j * F.TILE + i] == 0 and own_m[j * F.TILE + i] == mb


## Whether a graded road cell touches one of its corners.
static func _bend_by_road(rc: PackedByteArray, i: int, j: int) -> bool:
	const cw := F.TILE + 3
	var q := (j + 1) * cw + i + 1
	return rc[q] != 0 or rc[q + 1] != 0 or rc[q + cw] != 0 or rc[q + cw + 1] != 0


## The bend's tops: rectangles of one material inside a lattice cell (the surface is bilinear there: no cracks), lit by the bend.
## A bend's sheet lies this far over its neighbours: where a wide sheet's side meets two small ones, the sky stood in the crack as bright dots.
const LAP_M := 0.002

static func _emit_bends(buf: _Buf, field: F, gi0: int, gj0: int, own_m: PackedByteArray, sm: PackedByteArray, ch: PackedFloat32Array, rc: PackedByteArray,
		done: PackedByteArray, x_org: float, z_org: float) -> void:
	const T := F.TILE
	const W := T + 2
	const cw := W + 1
	const BL := F.BL
	var cs := F.CELL
	for j in T:
		for i in T:
			var mb := int(own_m[j * T + i])
			if not _bend_free(sm, done, own_m, i, j, mb):
				continue
			var wd := 1
			var dp := 1
			if not _bend_by_road(rc, i, j):
				var ie := (i / BL + 1) * BL
				var je := (j / BL + 1) * BL
				while i + wd < ie and _bend_free(sm, done, own_m, i + wd, j, mb) and not _bend_by_road(rc, i + wd, j):
					wd += 1
				while j + dp < je:
					var q := 0
					while q < wd and _bend_free(sm, done, own_m, i + q, j + dp, mb) and not _bend_by_road(rc, i + q, j + dp):
						q += 1
					if q < wd:
						break
					dp += 1
			for dj in dp:
				for q2 in wd:
					done[(j + dj) * T + i + q2] = 1
			var k0 := (j + 1) * cw + i + 1
			var k2 := (j + dp + 1) * cw + i + 1
			var y00 := ch[k0] * cs
			var y10 := ch[k0 + wd] * cs
			var y01 := ch[k2] * cs
			var y11 := ch[k2 + wd] * cs
			var x0 := x_org + float(i) * cs
			var x1 := x0 + float(wd) * cs
			var z0 := z_org + float(j) * cs
			var z1 := z0 + float(dp) * cs
			var col := _top[mb]
			buf.quad(Vector3(x0 - LAP_M, y00, z0 - LAP_M), Vector3(x1 + LAP_M, y10, z0 - LAP_M), Vector3(x1 + LAP_M, y11, z1 + LAP_M), Vector3(x0 - LAP_M, y01, z1 + LAP_M), Vector3.UP, col, col, col, col, _kind[mb >> 2], absf(y00 - y11) > absf(y10 - y01), mb)
			var e := buf.n.size()
			if (mb >> 2) == int(F.Mat.ROCK):          # rock breaks in planes: half the light is the lattice cell's own
				var fl := _bend_normal(field, gi0 + int(floor(float(i) / float(BL))) * BL + (BL >> 1), gj0 + int(floor(float(j) / float(BL))) * BL + (BL >> 1))
				var at: Array[Vector2i] = [Vector2i(i, j), Vector2i(i + wd, j), Vector2i(i + wd, j + dp), Vector2i(i, j + dp)]
				for k in 4:
					buf.n[e - 4 + k] = fl.lerp(_bend_normal(field, gi0 + at[k].x, gj0 + at[k].y), 0.5).normalized()
				continue
			buf.n[e - 4] = _bend_normal(field, gi0 + i, gj0 + j)
			buf.n[e - 3] = _bend_normal(field, gi0 + i + wd, gj0 + j)
			buf.n[e - 2] = _bend_normal(field, gi0 + i + wd, gj0 + j + dp)
			buf.n[e - 1] = _bend_normal(field, gi0 + i, gj0 + j + dp)


## A graded road cell: one sloped top from its corner heights, and a seam down (or up) to every neighbour that
## is not graded, so no crack opens between the ramp and the stepped ground beside it.
static func _emit_graded(buf: _Buf, i: int, j: int, ch: PackedFloat32Array, c: int, mb: int, hh: PackedInt32Array, sm: PackedByteArray, x_org: float, z_org: float, land := false, field: F = null, gi0 := 0, gj0 := 0) -> void:
	const W := F.TILE + 2
	const cw := W + 1
	var cs := F.CELL
	var pi := i + 1
	var pj := j + 1
	var y00 := ch[pj * cw + pi] * cs
	var y10 := ch[pj * cw + pi + 1] * cs
	var y01 := ch[(pj + 1) * cw + pi] * cs
	var y11 := ch[(pj + 1) * cw + pi + 1] * cs
	var x0 := x_org + float(i) * cs
	var x1 := x0 + cs
	var z0 := z_org + float(j) * cs
	var z1 := z0 + cs
	var col := _top[mb]
	var kd := _kind[mb >> 2]
	var nrm := Vector3(-((y10 + y11) - (y00 + y01)) * 0.5 / cs, 1.0, -((y01 + y11) - (y00 + y10)) * 0.5 / cs).normalized()
	if sm[pj * W + pi] == 1:                    # the bend's own tops: _emit_bends
		buf.quad(Vector3(x0, y00, z0), Vector3(x1, y10, z0), Vector3(x1, y11, z1), Vector3(x0, y01, z1), nrm, col, col, col, col, kd, absf(y00 - y11) > absf(y10 - y01), mb)
	# On a region page the low edge is the same ground bending, in its own stuff: as bare soil the shader hung dark turf over it, in paved squares too.
	var dim := 0.9 if land else 0.82
	var seam := Color(col.r * dim, col.g * dim, col.b * dim, 1.0)
	var skd := kd + 0.25 if land else KIND_SOIL
	var smb := mb if land else 0
	# [neighbour offset, edge end A, edge end B, outward normal]
	var p := pj * W + pi
	var edges := [
		[-1, Vector3(x0, y00, z0), Vector3(x0, y01, z1), Vector3.LEFT],
		[1, Vector3(x1, y10, z0), Vector3(x1, y11, z1), Vector3.RIGHT],
		[-W, Vector3(x0, y00, z0), Vector3(x1, y10, z0), Vector3.FORWARD],
		[W, Vector3(x0, y01, z1), Vector3(x1, y11, z1), Vector3.BACK],
	]
	for e: Array in edges:
		var nb: int = e[0]
		if sm[p + nb] != 0:
			continue
		var ny := float(hh[p + nb]) * cs
		var a: Vector3 = e[1]
		var b: Vector3 = e[2]
		var da := a.y - ny
		var db := b.y - ny
		if absf(da) < 0.001 and absf(db) < 0.001:
			continue
		var out: Vector3 = e[3]
		var q0 := a
		var q1 := b
		var q2 := Vector3(b.x, ny, b.z)
		var q3 := Vector3(a.x, ny, a.z)
		if minf(absf(da), absf(db)) > SEAM_M and (da > 0.0) == (db > 0.0):
			_bank_seam(buf, a, b, ny, out if da > 0.0 else -out, _class[mb >> 2] == 0 and not (da < 0.0 and _rock_by(field, gi0 + i, gj0 + j, nb)), col, _bare_rock(mb >> 2) if da > 0.0 else _rock_by(field, gi0 + i, gj0 + j, nb))
			continue
		if da >= -0.001 and db >= -0.001:
			_quad_facing(buf, q0, q1, q2, q3, out, seam, skd, smb)
		elif da <= 0.001 and db <= 0.001:
			_quad_facing(buf, q0, q1, q2, q3, -out, seam, skd, smb)
		else:
			_quad_facing(buf, q0, q1, q2, q3, out, seam, skd, smb)
			_quad_facing(buf, q0, q1, q2, q3, -out, seam, skd, smb)


## A seam taller than SEAM_M is a bank beside the road, and shows what a bank is made of: a lip of turf, then earth or
## (from 1 m) rock in the same absolute 0.5 m courses as the risers. It was one sheet in the verge's own green.
const SEAM_M := 0.3

## Rock that grew there, not laid stone or gravel: under it lies more of it, no earth.
static func _bare_rock(m: int) -> bool:
	return m == F.Mat.ROCK or m == F.Mat.SCREE or m == F.Mat.WET


## Whether the neighbour at `nb` (an offset in the padded tile) of cell (ci, cj) is bare rock: where it stands higher, the face between the
## two is its own, no bank of earth.
static func _rock_by(field: F, ci: int, cj: int, nb: int) -> bool:
	if not is_instance_valid(field):
		return false
	var i := ci + (nb if absi(nb) == 1 else 0)
	var j := cj + (0 if absi(nb) == 1 else signi(nb))
	return i >= 0 and j >= 0 and i < F.N and j < F.N and _bare_rock(field.cell_m(i, j) >> 2)


static func _bank_seam(buf: _Buf, a: Vector3, b: Vector3, ny: float, nrm: Vector3, turf: bool, top_col: Color, stone := false) -> void:
	var cs := F.CELL
	var above := ny > a.y                       # the bank stands over the road
	var hi := ny if above else minf(a.y, b.y)
	var lo := maxf(a.y, b.y) if above else ny
	var rock := stone or absf(hi - lo) >= 4.0 * cs - 0.01
	var y := hi
	var first := true
	var col := _earth[0]
	while y > lo + 0.001:
		var band := int(floor((y - 0.001) / (2.0 * cs)))
		var yl := maxf(lo, float(band) * 2.0 * cs)
		var kind := KIND_STONE if rock else KIND_SOIL
		if first and turf:
			yl = maxf(lo, y - cs)
			col = Color(top_col.r * 0.74, top_col.g * 0.74, top_col.b * 0.74, 1.0)
			kind = KIND_GRASS
		else:
			col = _strata[posmod(band * 5 + (band >> 2), _strata.size())] if rock else _earth[posmod(band, _earth.size())]
		first = false
		_quad_facing(buf, Vector3(a.x, y, a.z), Vector3(b.x, y, b.z), Vector3(b.x, yl, b.z), Vector3(a.x, yl, a.z), nrm, col, kind)
		y = yl
	# The sliver between the level courses and the ramp's own slope.
	if absf(a.y - b.y) > 0.001:
		var lev := lo if above else hi
		_quad_facing(buf, Vector3(a.x, lev, a.z), Vector3(b.x, lev, b.z), b, a, nrm, col, KIND_STONE if rock else KIND_SOIL)


## A quad whose front face looks along `nrm` (front faces wind opposite to (p1 - p0) x (p2 - p0) here, as the
## risers above do).
static func _quad_facing(buf: _Buf, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, col: Color, kind := KIND_SOIL, mat_byte := 0) -> void:
	var cr := (p1 - p0).cross(p2 - p0)
	if cr.length_squared() < 1e-10:
		cr = (p2 - p0).cross(p3 - p0)
	if cr.dot(nrm) > 0.0:
		buf.quad(p3, p2, p1, p0, nrm, col, col, col, col, kind, false, mat_byte)
	else:
		buf.quad(p0, p1, p2, p3, nrm, col, col, col, col, kind, false, mat_byte)
