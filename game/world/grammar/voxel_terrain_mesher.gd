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
	F.Mat.RUT: ["#6b4a2b", "#644526", "#5c3f24", "#553a20"],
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
}
const STRATA: Array[String] = ["#94826a", "#8c7a64", "#7c6a54", "#857460", "#807870", "#746452"]
const EARTH: Array[String] = ["#7a5533", "#6b4a2b", "#5c3f24"]

static var _top := PackedColorArray()
static var _strata := PackedColorArray()
static var _earth := PackedColorArray()
static var _kind := PackedFloat32Array()
static var _class := PackedByteArray()      # 0 turf, 1 earth, 2 rock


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
		match m:
			F.Mat.DIRT, F.Mat.RUT, F.Mat.SOIL, F.Mat.YARD, F.Mat.SAND, F.Mat.SILT:
				k = KIND_SOIL
				c = 1
			F.Mat.MUD:
				k = KIND_MUD
				c = 1
			F.Mat.COBBLE, F.Mat.COBBLE_Z, F.Mat.KERB, F.Mat.FLAG, F.Mat.GRAVEL, F.Mat.ROCK, F.Mat.SCREE:
				k = KIND_STONE
				c = 2
		kind[m] = k
		cls[m] = c
	var st := PackedColorArray()
	for hx in STRATA:
		st.append(Color(hx).srgb_to_linear() * Color(0.8, 0.8, 0.8, 1.0))
	var ea := PackedColorArray()
	for hx in EARTH:
		ea.append(Color(hx).srgb_to_linear() * Color(0.8, 0.8, 0.8, 1.0))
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


## Mesh arrays for tile `t` (index tj * TILES + ti) in world space. Call ensure_tables() on the main thread first.
static func build_tile(field: F, t: int) -> Array:
	const T := F.TILE
	const W := T + 2
	var ti := t % F.TILES
	var tj := t / F.TILES
	var gi0 := ti * T
	var gj0 := tj * T
	# Padded copies (1-cell apron from the neighbour tiles).
	var hh := PackedInt32Array()
	hh.resize(W * W)
	var own_h: PackedInt32Array = field.tiles_h[t]
	var own_m: PackedByteArray = field.tiles_m[t]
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
	var buf := _Buf.new()
	var x_org := float(gi0) * F.CELL - F.HALF
	var z_org := float(gj0) * F.CELL - F.HALF
	var cs := F.CELL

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
			for b in T + 1:
				var c := 0
				var nh := 0
				var cls := 0
				var mb := 0
				var has := false
				if b < T:
					var i := b if along_x else a
					var j := a if along_x else b
					var p := (j + 1) * W + (i + 1)
					c = hh[p]
					nh = hh[p + nb]
					if nh < c:
						has = true
						mb = int(own_m[j * T + i])
						cls = _class[mb >> 2]
				if run_start >= 0 and (not has or c != run_c or nh != run_n or cls != run_cls or (cls == 0 and mb != run_mb)):
					_emit_riser(buf, dir, a, run_start, b, run_c, run_n, run_cls, run_mb, x_org, z_org)
					run_start = -1
				if has and run_start < 0:
					run_start = b
					run_c = c
					run_n = nh
					run_cls = cls
					run_mb = mb
	return buf.arrays()


static func _emit_riser(buf: _Buf, dir: int, a: int, b0: int, b1: int, c: int, nh: int, cls: int, mb: int, x_org: float, z_org: float) -> void:
	var cs := F.CELL
	var top_col := _top[mb]
	var y_hi := c
	var first := true
	while y_hi > nh:
		var y_lo := nh
		var col: Color
		var kind := KIND_SOIL
		if cls == 0 and first:
			# Turf edge: one voxel of darker grass at the lip.
			y_lo = maxi(nh, c - 1)
			col = Color(top_col.r * 0.74, top_col.g * 0.74, top_col.b * 0.74, 1.0)
			kind = KIND_GRASS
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
		first = false
		var lo_col := col
		if y_lo == nh:
			lo_col = Color(col.r * 0.70, col.g * 0.70, col.b * 0.70, 1.0)   # contact shade at the foot
		var yt := float(y_hi) * cs
		var yb := float(y_lo) * cs
		match dir:
			0:
				var x := x_org + float(a) * cs
				var za := z_org + float(b0) * cs
				var zb := z_org + float(b1) * cs
				buf.quad(Vector3(x, yt, za), Vector3(x, yt, zb), Vector3(x, yb, zb), Vector3(x, yb, za), Vector3.LEFT, col, col, lo_col, lo_col, kind, false)
			1:
				var x2 := x_org + float(a + 1) * cs
				var za2 := z_org + float(b0) * cs
				var zb2 := z_org + float(b1) * cs
				buf.quad(Vector3(x2, yt, zb2), Vector3(x2, yt, za2), Vector3(x2, yb, za2), Vector3(x2, yb, zb2), Vector3.RIGHT, col, col, lo_col, lo_col, kind, false)
			2:
				var z := z_org + float(a) * cs
				var xa := x_org + float(b0) * cs
				var xb := x_org + float(b1) * cs
				buf.quad(Vector3(xb, yt, z), Vector3(xa, yt, z), Vector3(xa, yb, z), Vector3(xb, yb, z), Vector3.FORWARD, col, col, lo_col, lo_col, kind, false)
			3:
				var z2 := z_org + float(a + 1) * cs
				var xa2 := x_org + float(b0) * cs
				var xb2 := x_org + float(b1) * cs
				buf.quad(Vector3(xa2, yt, z2), Vector3(xb2, yt, z2), Vector3(xb2, yb, z2), Vector3(xa2, yb, z2), Vector3.BACK, col, col, lo_col, lo_col, kind, false)
		y_hi = y_lo
