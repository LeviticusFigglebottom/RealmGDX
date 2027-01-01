class_name OldBarrow
extends Node3D
## The earth of Belorgard's old barrow (site barrow_arch). It was a piece of its own in voxels, steep as a wall and of a green the ground beside
## it has not. Now its back is the ground's own: one sheet that leaves the meadow without an edge and rises over the chamber, drawn by the
## ground's material in the ground's colours, and the meadow's own plants grow on it (GroundCarpet asks `covers` and `y_at`). Stones of its
## old kerb stand at the foot, and lie bare where the turf has slid. What VoxelCraft still builds are the stones, the passage, the stair and
## the thorn, with a core of earth that stays under the sheet.
##   setup(overworld, field, xf)   the sheet, its stones and what one walks on
##   covers(x, z)                  is the sheet the ground there? y_at(x, z): how high (m, world); pure, any worker may ask
##   lifted(pos)                   somebody saved before it lay there is stood on it; who stood in the mouth, or off it, stays
## Local metres: +x right of the mouth, +z out of it, as the prop.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const SEED := 59                         # of its site (ValleySitePlan): a barrow_arch of another seed brings its own mound
const CELL := 0.25
const WIDE := 9.6                        # half its width, from the middle of the mouth's axis,
const BACK := 9.8                        # so far behind its middle,
const FRONT := 5.0                       # and so far before it
const MIDDLE_Z := -1.2
const CROWN := 6.25                      # over the forecourt's level
const FLAT := 0.12                       # of its half width is its back before it falls
const SQUARE := 2.3                      # how much of a long barrow it is, and how little of a cone
const GATE_X := 3.2                      # the portal's stones stand in it so wide,
const GATE_Z := 0.75                     # from here on forward
const CORE_IN := 0.45                    # the earth core stays so far under the sheet
const S := 0.0625
const LO := Vector2(-WIDE, MIDDLE_Z - BACK)
const HI := Vector2(WIDE, MIDDLE_Z + FRONT)
## Stones: [local x, local z, half width, half depth, height over the sheet]. The old kerb first, then three places where the turf has slid.
const KERB_EVERY := 1.55
const SCARS: Array[Vector2] = [Vector2(6.1, -3.4), Vector2(-5.6, -6.6), Vector2(-6.2, 1.2)]

var _h := PackedFloat32Array()
var made_ms := 0
var _nx := 0
var _nz := 0
var _in := Transform3D.IDENTITY


## 0 on the crown's middle, 1 at its foot.
static func out_at(x: float, z: float) -> float:
	var u := absf(x) / WIDE
	var v := (MIDDLE_Z - z) / BACK if z < MIDDLE_Z else (z - MIDDLE_Z) / FRONT
	return pow(pow(u, SQUARE) + pow(v, SQUARE), 1.0 / SQUARE)


## How much of the ground's own height counts there: none on the crown, all at the foot.
static func share(r: float) -> float:
	return smoothstep(FLAT, 1.0, r)


static func in_gate(x: float, z: float) -> bool:
	return z > GATE_Z and absf(x) < GATE_X


## What the earth core may reach at most, over the forecourt's level, wherever the ground beside the barrow lies.
static func core_top(x: float, z: float) -> float:
	return lerpf(CROWN, -0.75, share(minf(out_at(x, z) * 1.06, 1.0))) - CORE_IN


func setup(overworld: Node, field: F, xf: Transform3D) -> void:
	var t0 := Time.get_ticks_msec()
	name = "OldBarrow"
	transform = xf
	_in = xf.affine_inverse()
	_nx = roundi((HI.x - LO.x) / CELL) + 1
	_nz = roundi((HI.y - LO.y) / CELL) + 1
	var land := PackedFloat32Array()
	land.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			var w := xf * Vector3(LO.x + i * CELL, 0.0, LO.y + j * CELL)
			var g := field.surface_at(w.x, w.z)
			var cut := absf(LO.x + i * CELL) < 2.5 and LO.y + j * CELL > -6.0 and LO.y + j * CELL < 1.0      # the stair's cut is the mouth's affair
			land[j * _nx + i] = maxf(g, xf.origin.y) if cut else g
	_h.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			var x := LO.x + i * CELL
			var z := LO.y + j * CELL
			var r := out_at(x, z)
			var g := 0.0
			var n := 0
			var wide := clampi(int((1.0 - r) * 12.0), 0, 5)      # inside, the land under it is smoothed: its steps do not show through the turf
			for dj in range(-wide, wide + 1, maxi(wide, 1)):
				for di in range(-wide, wide + 1, maxi(wide, 1)):
					g += land[clampi(j + dj, 0, _nz - 1) * _nx + clampi(i + di, 0, _nx - 1)]
					n += 1
			g /= float(n)
			var sh := share(minf(r, 1.0))
			var swell := 0.4 * sh * (1.0 - sh) * sin(x * 0.9 + 1.3) * sin(z * 0.7 - 0.4)      # no grave is smooth after so many winters
			_h[j * _nx + i] = lerpf(xf.origin.y + CROWN, g, share(minf(r, 1.0))) + swell - 0.03 * smoothstep(0.94, 1.0, r)
	var faces := PackedVector3Array()
	var buf := M._Buf.new()
	for j in _nz - 1:
		for i in _nx - 1:
			if not _cell_in(i, j):
				continue
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				p.append(_node(i + c.x, j + c.y))
			var flip := absf(p[0].y - p[2].y) > absf(p[1].y - p[3].y)
			faces.append_array(PackedVector3Array([p[1], p[2], p[3], p[1], p[3], p[0]] if flip else [p[0], p[1], p[2], p[0], p[2], p[3]]))
			var mb := mat_at(p[0].x + CELL * 0.5, p[0].z + CELL * 0.5)
			var col := M.top_color(mb)
			var e := buf.n.size()
			buf.quad(p[0], p[1], p[2], p[3], Vector3.UP, col, col, col, col, M.KIND_GRASS if (mb >> 2) != F.Mat.DIRT else M.KIND_SOIL, flip, mb)
			for k: int in 4:
				buf.n[e + k] = _normal(i + [0, 1, 1, 0][k], j + [0, 0, 1, 1][k])
	var stones := _stones()
	var body := StaticBody3D.new()
	body.name = "OldBarrowGround"
	body.collision_layer = 1
	body.collision_mask = 0
	for f: PackedVector3Array in [faces, stones.col]:
		if f.is_empty():
			continue
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(f)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		body.add_child(cs)
	add_child(body)
	made_ms = Time.get_ticks_msec() - t0
	if not bool(overworld.get(&"visuals")):
		return
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, buf.arrays())
	var mi := MeshInstance3D.new()
	mi.name = "Turf"
	mi.mesh = mesh
	mi.material_override = overworld.call(&"home_ground_material") as Material
	add_child(mi)
	var batch: Kit.Batch = stones.batch
	var ms := MeshInstance3D.new()
	ms.name = "Stones"
	ms.mesh = batch.commit(overworld.call(&"material") as Material, overworld.call(&"glow_material") as Material)
	add_child(ms)


## Meadow, lusher at the foot where the water gathers, dry on the crown, bare earth in the scars.
static func mat_at(x: float, z: float) -> int:
	for sc: Vector2 in SCARS:
		if Vector2(x, z).distance_to(sc) + F._h2(roundi(x / CELL), roundi(z / CELL), 61) * 0.5 < 0.95:
			return F.Mat.DIRT * 4 + 1
	var r := out_at(x, z) + (F._h2(roundi(x / CELL / 3.0), roundi(z / CELL / 3.0), 62) - 0.5) * 0.14
	return (F.Mat.DRY if r < 0.20 else F.Mat.MEADOW) * 4 + int(F._h2(roundi(x / CELL / 4.0), roundi(z / CELL / 4.0), 63) * 3.0)


func _cell_in(i: int, j: int) -> bool:
	var x := LO.x + (i + 0.5) * CELL
	var z := LO.y + (j + 0.5) * CELL
	return out_at(x, z) < 1.0 and not in_gate(x, z)


func _node(i: int, j: int) -> Vector3:
	return Vector3(LO.x + i * CELL, _h[j * _nx + i] - transform.origin.y, LO.y + j * CELL)


func _normal(i: int, j: int) -> Vector3:
	var a := _h[j * _nx + maxi(i - 1, 0)] - _h[j * _nx + mini(i + 1, _nx - 1)]
	var b := _h[maxi(j - 1, 0) * _nx + i] - _h[mini(j + 1, _nz - 1) * _nx + i]
	return Vector3(a, CELL * 2.0, b).normalized()


func covers(x: float, z: float) -> bool:
	var p := _in * Vector3(x, 0.0, z)
	return p.x > LO.x and p.z > LO.y and p.x < HI.x and p.z < HI.y and _cell_in(int((p.x - LO.x) / CELL), int((p.z - LO.y) / CELL))


func y_at(x: float, z: float) -> float:
	var p := _in * Vector3(x, 0.0, z)
	var u := clampf((p.x - LO.x) / CELL, 0.0, float(_nx - 1) - 0.001)
	var v := clampf((p.z - LO.y) / CELL, 0.0, float(_nz - 1) - 0.001)
	var i := int(u)
	var j := int(v)
	var k := j * _nx + i
	return lerpf(lerpf(_h[k], _h[k + 1], u - i), lerpf(_h[k + _nx], _h[k + _nx + 1], u - i), v - j)


func ground_mat(x: float, z: float) -> int:
	var p := _in * Vector3(x, 0.0, z)
	return mat_at(LO.x + (floorf((p.x - LO.x) / CELL) + 0.5) * CELL, LO.y + (floorf((p.z - LO.y) / CELL) + 0.5) * CELL)


func lifted(pos: Vector3) -> Vector3:
	if not covers(pos.x, pos.z):
		return pos
	var p := _in * pos
	if p.z > -5.6 and absf(p.x) < 2.2 and p.y < 4.9:      # in the passage, or on its stair
		return pos
	var y := y_at(pos.x, pos.z)
	return Vector3(pos.x, y + 0.05, pos.z) if pos.y < y - 0.1 else pos


## {batch, col}: the kerb round its foot, with gaps, and the stones that came out where the turf slid. Every one goes well into the earth.
func _stones() -> Dictionary:
	var pal := VoxelPalette.new(&"overworld")
	var batch := Kit.Batch.new()
	var col := PackedVector3Array()
	var rows: Array = []
	var at := 0.0
	var was := Vector2.INF
	for k in 721:
		var a := TAU * float(k) / 720.0
		var d := Vector2(sin(a), -cos(a))
		var t := 1.0
		for _q in 6:
			t *= 0.90 / maxf(out_at(d.x * t * 8.0, MIDDLE_Z + d.y * t * 8.0), 0.01)
		var p := Vector2(d.x * t * 8.0, MIDDLE_Z + d.y * t * 8.0)
		at += p.distance_to(was) if was.is_finite() else KERB_EVERY
		was = p
		if at < KERB_EVERY or p.y > 2.6:
			continue
		at = 0.0
		var n := rows.size()
		if F._h2(n, 7, 59) < 0.24:                          # carted off for somebody's wall
			rows.append([])
			continue
		rows.append([p, 0.30 + 0.16 * F._h2(n, 1, 59), 0.20 + 0.08 * F._h2(n, 2, 59), 0.28 + 0.42 * F._h2(n, 3, 59), a + (F._h2(n, 4, 59) - 0.5) * 0.5])
	for sc: Vector2 in SCARS:
		for k in 4:
			var n2 := int(sc.x * 10.0) + k
			rows.append([sc + Vector2(F._h2(n2, 1, 60) - 0.5, F._h2(n2, 2, 60) - 0.5) * 1.5, 0.22 + 0.22 * F._h2(n2, 3, 60), 0.2 + 0.14 * F._h2(n2, 4, 60), 0.10 + 0.20 * F._h2(n2, 5, 60), TAU * F._h2(n2, 6, 60)])
	for row: Array in rows:
		if row.is_empty():
			continue
		var p: Vector2 = row[0]
		var w := transform * Vector3(p.x, 0.0, p.y)
		var half := Vector3(float(row[1]), 0.0, float(row[2])) / S
		var tall := int(float(row[3]) / S)
		var size := Vector3i(int(half.x) * 2 + 6, tall + 16, int(half.z) * 2 + 6)
		var vol := VoxelVolume.new()
		vol.create(size)
		pal.apply_to(vol)
		vol.fill_blob(Vector3(size.x * 0.5, tall * 0.5 + 5.0, size.z * 0.5), Vector3(half.x, tall * 0.5 + 8.0, half.z), PackedInt32Array(pal.groups[&"stone"]), 0.22, int(p.x * 31.0 + p.y * 7.0) & 0x3ff, false)      # theme-lint: ok (a palette group)
		for z in size.z:                                    # moss on what lies up
			for x in size.x:
				var top := vol.get_column_top(x, z)
				if top > 12 and VoxelVolume.hash3(x / 3, 5, z / 3) < 0.5:
					vol.set_voxel(x, top, z, pal.ppick(&"moss", x, top, z))
		var off := Vector3(-size.x * 0.5, -14.0, -size.z * 0.5)
		var xf := Transform3D(Basis(Vector3.UP, -float(row[4])), Vector3(p.x, y_at(w.x, w.z) - transform.origin.y, p.y))
		for sf: Array in _surfaces(vol, Vector2i(size.x, size.z), off):
			batch.add_arrays(sf[0], xf, sf[1])
		var c: Variant = vol.build_collision(Vector2i.ZERO, Vector2i(size.x, size.z), S, off)
		if c is PackedVector3Array:
			col.append_array(xf * (c as PackedVector3Array))
	return {"batch": batch, "col": col}


static func _surfaces(vol: VoxelVolume, size: Vector2i, off: Vector3) -> Array:
	var mesh: ArrayMesh = vol.build_mesh_merged(Vector2i.ZERO, size, S, off)
	var out: Array = []
	for i in mesh.get_surface_count():
		out.append([mesh.surface_get_arrays(i), mesh.surface_get_name(i) == "glow"])
	return out
