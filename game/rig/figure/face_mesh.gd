class_name FaceMesh
extends RefCounted
## The part of a head that moves: eyes under lids, brows, lips with teeth behind them. Drawn as small shaped planes over the
## sculpted head (as HandMesh draws hands), in the same vertex layout, so it costs no draw call and no material.
##
## A cell of a sculpted head is a centimetre; an eye is five of them. So nothing here is made of cells: each eye is a ball
## in its socket with an iris that turns, each lid a shell round the ball, each brow a tapering strip on the brow's own
## curve, and the mouth a pair of lips whose edges carry the dark, the teeth and the tongue between them, folded to a line
## when it is shut. Twelve bones move it (FigureOps.EXTRA's first twelve; FacePlay sets them); at rest all are where the
## head is.
##
## Space: the head bone's own, metres; built in the head's units and scaled by `k`.

const R := 0.95                    # the ball of an eye
const YAW := 0.24                  # how far each eye's opening looks outward
const COLS := 10
const SKIN := float(VoxelPalette.Surface.SKIN)

var f: Dictionary
var n: Dictionary
var o: FigureOps
var k := 1.0
var rig := {}                      # what FacePlay needs: where the balls and brows and corners are, and which way they slide
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _sculptor: Object
var _own := PackedInt32Array()
var _ramps := {}


## The middle of an eye's ball (head units), side -1 the right one.
static func ball(nn: Dictionary, s: int) -> Vector3:
	var z := 2.62 - (0.08 if float(nn.ridge) > 0.3 else 0.0)
	return Vector3(s * (float(nn.eye_x) - R * sin(YAW)), float(nn.eye_y), z - R * cos(YAW))


static func build(face: Dictionary, ops: FigureOps, sculptor: Object, size: float) -> FaceMesh:
	var m := FaceMesh.new()
	m.f = face
	m.n = face.num
	m.o = ops
	m.k = size / 16.0
	m._sculptor = sculptor
	for q: StringName in [&"skin", &"blush", &"stubble", &"scar", &"woad", &"kohl", &"tattoo"]:
		if ops.mats.has(q):
			m._own.append(ops.mats[q])
	m._eyes()
	m._brows()
	m._mouth()
	m._mole()
	m._freckles()
	return m


func arrays() -> Array:
	var a := []
	if _v.is_empty():
		return a
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_BONES] = _b
	a[Mesh.ARRAY_WEIGHTS] = _w
	a[Mesh.ARRAY_INDEX] = _i
	return a


## The corners are in a mesh: only `rig` is wanted from now on.
func forget() -> void:
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()
	_uv = PackedVector2Array()
	_b = PackedInt32Array()
	_w = PackedFloat32Array()
	_i = PackedInt32Array()
	_ramps.clear()
	_sculptor = null


# ---------- putting corners down ----------

func _tone(mat: StringName, t: float) -> Color:
	if not _ramps.has(mat):
		_ramps[mat] = o.ramp_of(o.mats[mat])
	return HandMesh.shade(_ramps[mat], t)


## One corner. `on` = [[bone, weight], ...] beside the head, which has the rest.
func _pt(p: Vector3, nrm: Vector3, col: Color, surf: float, on := []) -> int:
	_v.append(p * k)
	_n.append(nrm.normalized())
	_c.append(col)
	_uv.append(Vector2(0.0, surf))
	var left := 1.0
	var bs := [2, 0, 0, 0]
	var ws := [0.0, 0.0, 0.0, 0.0]
	var j := 1
	for e: Array in on:
		if float(e[1]) > 0.002 and j < 4:
			bs[j] = int(e[0])
			ws[j] = minf(float(e[1]), left)
			left -= float(ws[j])
			j += 1
	ws[0] = left
	for q in 4:
		_b.append(bs[q])
		_w.append(ws[q])
	return _v.size() - 1


func _tri(a: int, b: int, c: int) -> void:
	# Godot's front faces run clockwise: whichever way round the corners came, the face looks along their normals
	var g := (_v[b] - _v[a]).cross(_v[c] - _v[a])
	if g.dot(_n[a] + _n[b] + _n[c]) > 0.0:
		_i.append_array([a, c, b])
	else:
		_i.append_array([a, b, c])


func _quad(a: int, b: int, c: int, d: int) -> void:
	_tri(a, b, c)
	_tri(a, c, d)


## A sheet of corners, row by row.
func _sheet(grid: Array) -> void:
	for j in grid.size() - 1:
		for i in (grid[j] as Array).size() - 1:
			_quad(grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])


func _bone(b: StringName) -> int:
	return FigureOps.bone_index(b)


## The head's front at points (x, y), head units; where nothing of the face lies there, `missing`.
func _front(pts: PackedVector2Array, missing := -1000.0) -> PackedFloat32Array:
	var q := PackedVector2Array()
	for p in pts:
		q.append(p * k)
	var r: PackedFloat32Array = _sculptor.call(&"front", 2, q, _own)
	for i in r.size():
		r[i] = r[i] / k if r[i] > -900.0 else missing
	return r


func _young() -> bool:
	return str(f.get("age", "adult")) == "child"


# ---------- eyes ----------

func _eyes() -> void:
	rig.balls = []
	rig.axes = []
	rig.shut = 0.0
	for s: int in [-1, 1]:
		var c := ball(n, s)
		(rig.balls as Array).append(c * k)
		(rig.axes as Array).append(Vector3(cos(YAW), 0, -s * sin(YAW)))
		if s > 0 and f.get("eyepatch", false):
			continue
		_eye(s, c)


func _eye(s: int, c: Vector3) -> void:
	var side := "_r" if s < 0 else "_l"
	var lid_b := _bone(StringName("lid" + side))
	var low_b := _bone(StringName("low" + side))
	var iris_b := _bone(StringName("iris" + side))
	var ew := float(n.eye_w)
	var az0 := asin(clampf(ew / R, 0.2, 0.95))
	var up := float(n.eye_up)
	var lo := float(n.eye_lo)
	var tilt := tan(float(n.tilt))
	var hood := float(n.hood)
	var peak := float(n.peak)
	var at := func(t: float, h: float, r: float) -> Vector3:
		var az := s * (t * az0 + YAW)
		var el := asin(clampf(h / R, -0.98, 0.98))
		return c + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * r
	# the two edges, as heights over the ball's middle, by t from the nose (-1) outward (1)
	var edge_up := func(t: float) -> float:
		var u := clampf(t, -1.0, 1.0)
		var w := u - peak * (1.0 - u * u)
		var h := up * pow(maxf(1.0 - pow(absf(w), 2.3), 0.0), 0.75)
		h -= up * hood * 0.55 * smoothstep(-0.2, 0.8, u) * (1.0 - u * u)
		return h + tilt * t * ew
	var edge_lo := func(t: float) -> float:
		var u := clampf(t, -1.0, 1.0)
		var w := u + 0.18 * (1.0 - u * u)
		return -lo * pow(maxf(1.0 - pow(absf(w), 2.1), 0.0), 0.8) + tilt * t * ew
	var ang := func(h: float) -> float: return asin(clampf(h / R, -0.98, 0.98))
	var gap0: float = float(ang.call(edge_up.call(0.0))) - float(ang.call(edge_lo.call(0.0)))
	rig.shut = maxf(float(rig.shut), gap0)
	# the white
	var ids: Array = []
	for j in 7:
		var row: Array = []
		for i in 9:
			var t := lerpf(-1.18, 1.18, float(i) / 8.0)
			var h := lerpf(-lo - 0.12, up + 0.12, float(j) / 6.0)
			var p: Vector3 = at.call(t, h, R)
			var dark := 0.75 * smoothstep(0.35, 1.0, (h - float(edge_lo.call(t))) / maxf(float(edge_up.call(t)) - float(edge_lo.call(t)), 0.05)) + 0.5 * smoothstep(0.7, 1.1, absf(t))     # the lid's shadow, the corners
			var col := _tone(&"eye_white", clampf(dark, 0.0, 1.6))
			if absf(t) > 0.85:
				col = col.lerp(_tone(&"blush", 1.4), 0.45 if t < 0.0 else 0.25)
			row.append(_pt(p, p - c + Vector3(0, 0.2, 0.5), col, SKIN))
		ids.append(row)
	_sheet(ids)
	_iris(s, c, iris_b)
	# lids: shells that ride a hair over the ball and dive under the skin at the socket's rim
	var bell := func(t: float) -> float:
		return clampf((float(ang.call(edge_up.call(t))) - float(ang.call(edge_lo.call(t)))) / gap0, 0.0, 1.0)
	var woman := float(n.lash)
	var bag := float(n.bag)
	for top: bool in [true, false]:
		var edge: Callable = edge_up if top else edge_lo
		var far := 0.90 if top else -0.88
		# [share of the way from the edge to the rim, height over the ball, tone, share of the bone]
		var prof: Array = [[0.0, -0.03, 2.2, 1.0], [0.0, 0.05, 1.5, 1.0], [0.1, 0.11, 0.75, 1.0], [0.45, 0.13, 0.62, 0.85], [0.66, 0.13, 1.5 if hood < 0.3 else 1.15, 0.5], [0.82, 0.09, 1.05, 0.15], [1.0, -0.14, 1.1, 0.0]]
		if not top:
			prof = [[0.0, -0.03, 1.6, 1.0], [0.0, 0.045, 0.85, 1.0], [0.14, 0.075, 0.6, 1.0], [0.5, 0.06 + bag * 0.05, 0.9 + bag * 0.25, 0.6], [0.72, 0.03 + bag * 0.02, 1.05 + bag * 0.7, 0.2], [1.0, -0.14, 1.1, 0.0]]
		var grid: Array = []
		for pr: Array in prof:
			var row: Array = []
			for i in COLS + 1:
				var t := lerpf(-1.42, 1.42, float(i) / COLS)
				var h := lerpf(float(edge.call(t)), far, float(pr[0]))
				var p: Vector3 = at.call(t, h, R + float(pr[1]))
				var nrm := (p - c).normalized() + Vector3(0, 0.12 if top else 0.05, 0.55)
				var col := _tone(&"skin", float(pr[2]))
				if float(pr[0]) == 0.0:
					if top:
						col = _tone(&"lash", 0.0).lerp(_tone(&"skin", 1.6), clampf(1.15 - woman * 0.8, 0.0, 0.55) if absf(t) < 1.05 else 0.85)
					else:
						col = _tone(&"blush", 1.5).lerp(_tone(&"lash", 0.0), 0.15 + woman * 0.12)
				row.append(_pt(p, nrm, col, SKIN, [[lid_b if top else low_b, float(bell.call(t)) * float(pr[3])]]))
			grid.append(row)
		_sheet(grid)
	# the lash line: a dark edge proud of the lid, thicker toward the outer corner; a woman's ends in a flick
	var th := 0.045 + 0.05 * woman
	var ink := _tone(&"lash", 0.0)
	var a0: Array = []
	var a1: Array = []
	for i in 9:
		var t := lerpf(-0.92, 1.0, float(i) / 8.0)
		var h := float(edge_up.call(t))
		var wide := th * (0.45 + 0.75 * smoothstep(-1.0, 0.8, t)) * (0.55 if i == 0 else 1.0)
		var on := [[lid_b, float(bell.call(t))]]
		var p0: Vector3 = at.call(t, h - 0.012, R + 0.075)
		var p1: Vector3 = at.call(t, h + wide, R + 0.105)
		a0.append(_pt(p0, p0 - c + Vector3(0, 0.1, 0.5), ink, SKIN, on))
		a1.append(_pt(p1, p1 - c + Vector3(0, 0.1, 0.5), ink, SKIN, on))
	_sheet([a0, a1])
	if woman > 0.3 and not _young():
		var tip: Vector3 = at.call(1.24, float(edge_up.call(1.0)) + 0.13, R + 0.10)
		_tri(a0[8], _pt(tip, tip - c, ink, SKIN, [[lid_b, 0.1]]), a1[8])


## Iris and pupil: rings about the way the eye looks at rest, with a catch of light.
func _iris(s: int, c: Vector3, bone: int) -> void:
	var glass := float(VoxelPalette.Surface.GLASS)
	var ax := Vector3(sin(s * YAW * 0.8), 0.03, cos(YAW * 0.8)).normalized()
	var ux := Vector3(0, 1, 0).cross(ax).normalized()
	var uy := ax.cross(ux)
	var on := [[bone, 1.0]]
	var ir := float(n.iris)
	var light := _tone(&"iris", 0.2)
	var deep := _tone(&"iris", 1.7)
	var black := _tone(&"pupil", 0.0)
	var milky: bool = f.get("milky_eye", false) and s > 0
	if milky:
		light = _tone(&"eye_white", 0.5)
		deep = _tone(&"eye_white", 1.6)
		black = _tone(&"eye_white", 0.9)
	var pr := ir * (0.52 if _young() else 0.46)
	# [inner radius, outer, height, colour in, colour out, surface, how much lighter below]: light goes in at the top and lands low
	for ring: Array in [[0.0, pr, 0.014, black, black, glass, 0.0], [pr, ir * 0.84, 0.013, deep, light, SKIN, 0.45], [ir * 0.84, ir, 0.012, deep, deep.lerp(Color.BLACK, 0.45), SKIN, 0.0]]:
		var rows: Array = [[], []]
		for q in 13:
			var a := TAU * (q % 12 + 0.5) / 12.0
			var d := ux * cos(a) + uy * sin(a)
			var shade := 1.0 - float(ring[6]) * sin(a)
			for e in 2:
				var th := float(ring[e]) / R
				var p := c + (ax * cos(th) + d * sin(th)) * (R + float(ring[2]))
				var col: Color = ring[3 + e]
				(rows[e] as Array).append(_pt(p, p - c + Vector3(0, 0.15, 0.4), Color(col.r * shade, col.g * shade, col.b * shade), ring[5], on))
		_sheet(rows)
	if milky:
		return
	var gl := _tone(&"glint", 0.0)
	var g0 := c + (ax + (ux * -0.13 + uy * 0.13) / R).normalized() * (R + 0.022)
	var e0 := ir * 0.24
	var q4: Array = []
	for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		q4.append(_pt(g0 + ux * d.x * e0 + uy * d.y * e0, ax, gl, SKIN, [[bone, 0.55]]))
	_quad(q4[0], q4[1], q4[2], q4[3])


# ---------- brows ----------

func _brows() -> void:
	rig.brow_at = []
	rig.brow_up = []
	rig.brow_out = []
	if f.get("masked", false):
		return
	const SEG := 7
	var th := float(n.brow_h)
	var y0 := float(n.eye_y) + float(n.brow_y)
	var joined: bool = n.one_brow
	for s: int in [-1, 1]:
		var on := [[_bone(&"brow_r" if s < 0 else &"brow_l"), 1.0]]
		var x0 := 0.12 if joined else float(n.brow_x)
		var x1 := float(n.brow_x) + float(n.brow_l)
		if FigureGarb.CLOSE.has(str(f.get("hat", ""))) or ["hood", "pointed_hood", "cowl", "coif", "kerchief", "bascinet"].has(str(f.get("hat", ""))):
			x1 = minf(x1, 1.9)              # its end is under the cloth, not on it
		var pts := PackedVector2Array()
		for i in SEG + 1:
			var t := float(i) / SEG
			var y := y0 + float(n.brow_arch) * sin(clampf((t - 0.05) / 0.95, 0.0, 1.0) * PI * 0.86) * 1.3 - float(n.brow_tilt) * (t - 0.5) * 1.3 - float(n.brow_end) * 0.35 * maxf(t - 0.6, 0.0)
			var wide := th * (0.62 + 0.5 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.72 * smoothstep(0.55, 1.0, t))
			for e: float in [1.0, 0.0, -1.0]:
				pts.append(Vector2(s * lerpf(x0, x1, t), y + e * wide))
		# the forehead under a brow is hills of its own, and the brow slides over them: it rides on the highest near it
		var zs := _front(pts, 0.0)
		for off: Vector2 in [Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0, 0.16), Vector2(0, -0.16)]:
			var by := PackedVector2Array()
			for q in pts:
				by.append(q + off)
			var there := _front(by, 0.0)
			for i in zs.size():
				if zs[i] != 0.0 and there[i] - zs[i] < 0.4:
					zs[i] = maxf(zs[i], there[i])
		var grid: Array = []
		for i in SEG + 1:
			var t := float(i) / SEG
			var row: Array = []
			for e in 3:
				var q := pts[i * 3 + e]
				var z := zs[i * 3 + e] if zs[i * 3 + e] != 0.0 else zs[i * 3 + 1]
				# toward the temple the head falls away in a curve and the strip is straight between its corners: higher there
				for j: int in [i - 1, i + 1]:
					if j >= 0 and j <= SEG and zs[j * 3 + e] != 0.0:
						z += minf(absf(zs[j * 3 + e] - zs[i * 3 + e]) * 0.2, 0.07)
				# drawn in tufts: each length of it a little lighter or darker than the next, its lower edge in shade
				var tn: float = float([0.0, 0.5, 1.4][e]) + (0.35 if i % 2 == 0 else -0.1)
				var fade := 0.45 if (i == 0 and not joined) or i == SEG else 0.0
				row.append(_pt(Vector3(q.x, q.y, z + (0.035 if e != 1 else 0.07 + th * 0.45)), Vector3(s * lerpf(0.15, 0.9, t), [0.55, 0.12, -0.25][e], 1.0),
					_tone(&"brow", tn).lerp(_tone(&"skin", 1.0), fade), 0.0, on))
			grid.append(row)
		_sheet(grid)
		# which way it slides: up the forehead's own slope
		var mx := lerpf(x0, x1, 0.45) * s
		var zz := _front(PackedVector2Array([Vector2(mx, y0), Vector2(mx, y0 + 0.35), Vector2(mx + s * 0.3, y0)]), -900.0)
		var slope := clampf((zz[1] - zz[0]) / 0.35, -0.9, 0.25) if zz[1] > -800.0 and zz[0] > -800.0 else -0.3
		var side := clampf((zz[2] - zz[0]) / 0.3, -1.0, 0.1) if zz[2] > -800.0 and zz[0] > -800.0 else -0.4
		var u := Vector3(0, 1, slope).normalized()
		var r := Vector3(s, 0, side).normalized()
		(rig.brow_at as Array).append(Vector3(mx, y0, maxf(zz[0], 1.5)) * k)
		(rig.brow_up as Array).append(u)
		(rig.brow_out as Array).append(r.cross(u).normalized() * s)       # outward from the face


# ---------- the mouth ----------

func _mouth() -> void:
	rig.corner_at = [Vector3.ZERO, Vector3.ZERO]
	rig.corner_out = [Vector3(-1, 0, 0), Vector3(1, 0, 0)]
	if f.get("masked", false):
		return
	const N := 12
	var my := float(n.mouth_y)
	var mw := float(n.mouth_w)
	var up := float(n.lip_up)
	var lo := float(n.lip_lo)
	var cor := float(n.corner)
	var bow := float(n.bow) * (0.5 if str(f.get("sex", "m")) == "m" else 1.0)
	if ["short", "full", "long", "forked"].has(str(f.get("beard", ""))):
		up *= 0.5
	var lost := {}
	if f.get("lost_teeth", false):
		lost = {4: true, 7: true}
	elif f.get("gap_tooth", false):
		lost = {6: true}
	# rows from the top edge of the upper lip to the lower edge of the lower
	var y_at := func(t: float, row: int) -> float:
		var a := absf(t)
		var mid := my + cor * a * a * 1.3 - cor * 0.35
		var open := 0.016 * (1.0 - a * a * a)
		match row:
			0: return mid + open + up * pow(maxf(1.0 - pow(a, 1.9), 0.0), 0.8) - bow * exp(-pow(t * 5.0, 2.0))
			1: return mid + open + up * 0.5 * (1.0 - a * a)
			2, 3, 4, 5: return mid + open * (1.0 - 2.0 * (row - 2) / 4.0)
			6: return mid - open
			7: return mid - open - lo * 0.5 * (1.0 - a * a)
			_: return mid - open - lo * pow(maxf(1.0 - pow(a, 2.4), 0.0), 0.8)
	var pts := PackedVector2Array()
	for r in 9:
		for i in N + 1:
			var t := lerpf(-1.0, 1.0, float(i) / N)
			pts.append(Vector2(t * mw, y_at.call(t, r)))
	var mid_z := _front(PackedVector2Array([Vector2(0, my), Vector2(-mw, my + cor), Vector2(mw, my + cor), Vector2(-mw - 0.25, my + cor), Vector2(mw + 0.25, my + cor)]), 2.55)
	var zs := _front(pts, -900.0)
	var over := float(n.over)
	var proud := [0.012, 0.085 + maxf(over, 0.0) * 0.7, 0.05 + maxf(over, 0.0) * 0.5, 0.045, 0.045, 0.045, 0.05 + maxf(-over, 0.0) * 0.5, 0.10 + maxf(-over, 0.0) * 0.7, 0.012]
	var share := [0.0, 0.0, 0.0, 0.36, 0.72, 0.9, 1.0, 1.0, 1.0]
	var pos: Array = []
	for r in 9:
		var row: Array = []
		for i in N + 1:
			var q := pts[r * (N + 1) + i]
			var z := zs[r * (N + 1) + i]
			var a := absf(lerpf(-1.0, 1.0, float(i) / N))
			if z < -800.0 or absf(z - mid_z[0]) > 0.9:
				z = lerpf(mid_z[0], mid_z[1], a * a)
			row.append(Vector3(q.x, q.y, z + float(proud[r]) * (1.0 - a * a * 0.55)))
		pos.append(row)
	var up_b := _bone(&"lip_up")
	var lo_b := _bone(&"lip_low")
	var corners := [_bone(&"mouth_r"), _bone(&"mouth_l")]
	var weigh := func(i: int, r: int) -> Array:
		var t := lerpf(-1.0, 1.0, float(i) / N)
		var c := pow(absf(t), 1.7)
		return [[corners[0 if t < 0.0 else 1], c], [up_b, (1.0 - c) * (1.0 - float(share[r]))], [lo_b, (1.0 - c) * float(share[r])]]
	var skin_t := _tone(&"skin", 1.0)
	var ink := _tone(&"mouth_line", 0.0)
	var lean := {0: 0.3, 1: 0.05, 2: -0.35, 6: 0.35, 7: 0.25, 8: -0.3}
	# each band has corners of its own, so its colour ends in a clean line
	for band: Array in [[0, 1, &"lip", 1.0, 1.15], [1, 2, &"lip", 1.15, 1.75], [2, 3, &"teeth", 0.0, 0.0], [3, 4, &"mouth_gap", 0.0, 0.0], [4, 5, &"tongue", 0.6, 0.6], [5, 6, &"mouth_line", 0.0, 0.0], [6, 7, &"lip", 0.55, 0.2], [7, 8, &"lip", 0.2, 0.95]]:
		for i in N:
			var mat: StringName = band[2]
			if mat == &"teeth" and (lost.has(i) or i < 2 or i > N - 3):
				mat = &"mouth_gap"
			var ids: Array = []
			for e: Array in [[band[0], i, band[3]], [band[0], i + 1, band[3]], [band[1], i + 1, band[4]], [band[1], i, band[4]]]:
				var p: Vector3 = pos[e[0]][e[1]]
				var a := absf(lerpf(-1.0, 1.0, float(e[1]) / N))
				var col := _tone(mat, float(e[2]))
				if mat == &"lip":
					col = col.lerp(skin_t, smoothstep(0.7, 1.0, a) * 0.55 + (0.3 if int(e[0]) in [0, 8] else 0.0))
				elif mat == &"teeth" and i % 2 == 0:
					col = col.darkened(0.07)
				ids.append(_pt(p, Vector3(p.x * 0.35, float(lean.get(int(e[0]), 0.0)), 1.0), col, SKIN, weigh.call(int(e[1]), int(e[0]))))
			_quad(ids[0], ids[1], ids[2], ids[3])
	# the line between the lips, always there, a little proud, thickest in the middle and running out at the corners
	var l0: Array = []
	var l1: Array = []
	for i in N + 1:
		var t := lerpf(-1.0, 1.0, float(i) / N)
		var p: Vector3 = pos[2][i]
		var h := 0.034 * (1.0 - pow(absf(t), 3.0) * 0.6)
		var w: Array = weigh.call(i, 2)
		l0.append(_pt(p + Vector3(0, h * 0.5, 0.012), Vector3(p.x * 0.3, 0, 1), ink, SKIN, w))
		l1.append(_pt(p + Vector3(0, -h, 0.012), Vector3(p.x * 0.3, 0, 1), ink, SKIN, w))
	_sheet([l0, l1])
	for j in 2:
		var s := -1.0 if j == 0 else 1.0
		rig.corner_at[j] = Vector3(s * mw, my + cor, mid_z[1 + j]) * k
		rig.corner_out[j] = Vector3(s * 0.25, 0, clampf(mid_z[3 + j] - mid_z[1 + j], -0.35, 0.0)).normalized()


## A mole: a small dark bead on the cheek, the chin, by the nose or over the brow.
func _mole() -> void:
	var m := float(f.get("mole", 0.0))
	if m <= 0.0:
		return
	var at: Vector2 = [Vector2(-1.35, 2.35), Vector2(1.2, 2.25), Vector2(1.7, 2.9), Vector2(-0.95, 1.55), Vector2(0.55, 5.3), Vector2(-1.8, 3.1)][int(m * 6.0) % 6]
	var z := _front(PackedVector2Array([at]), 0.0)[0]
	if z == 0.0:
		return
	var col := _tone(&"skin", 2.4).lerp(Color("#24120c"), 0.45)
	var c := Vector3(at.x, at.y, z)
	var mid := _pt(c + Vector3(at.x * 0.02, 0, 0.055), Vector3(at.x * 0.3, 0.3, 1), col.lightened(0.08), SKIN)
	var ring: Array = []
	for i in 7:
		var a := TAU * (i % 6) / 6.0
		ring.append(_pt(c + Vector3(cos(a) * 0.075, sin(a) * 0.075, -0.02), Vector3(cos(a), sin(a), 0.8), col, SKIN))
	for i in 6:
		_tri(mid, ring[i], ring[i + 1])


## Freckles: small flat dots over the nose and the cheeks, thickest beside the nose.
func _freckles() -> void:
	if not (f.get("freckles", false) or "freckles" in (f.get("marks", []) as Array)):
		return
	var sd := int(f.get("seed", 0))
	var pts := PackedVector2Array()
	for i in 34:
		var u := FigureFaces.roll(sd + i * 31, 610) * 2.0 - 1.0
		var x := signf(u) * pow(absf(u), 1.3) * 2.0
		pts.append(Vector2(x, 2.98 + (FigureFaces.roll(sd + i * 17, 611) - 0.5) * (0.95 - absf(x) * 0.2) - absf(x) * 0.06))
	var zs := _front(pts, 0.0)
	for i in pts.size():
		if zs[i] == 0.0:
			continue
		var r := 0.034 + 0.03 * FigureFaces.roll(sd + i, 612)
		var col := _tone(&"skin", 1.7).lerp(Color("#5a2a14"), 0.22 + 0.16 * FigureFaces.roll(sd + i, 613))
		var c := Vector3(pts[i].x, pts[i].y, zs[i] + 0.02)
		var side := Vector3(1, 0, clampf(-c.x * 0.45, -0.9, 0.9)).normalized()
		var q: Array = []
		for a: Vector2 in [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)]:
			q.append(_pt(c + side * a.x * r + Vector3(0, a.y * r, 0), Vector3(c.x * 0.4, 0.1, 1), col, SKIN))
		_quad(q[0], q[1], q[2], q[3])
