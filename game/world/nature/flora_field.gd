class_name FloraField
extends Node3D
## Every tree, shrub and stone near the players as whole-world MultiMeshes: per variant one of its near mesh (every
## leaf, casting shadows, within NEAR_M of a lens) and one of its middle mesh (to MID_M). Each plant changes level by
## its own distance in nature_tree.gdshader (`lod_hide`), so a level is one draw call a variant wherever the players
## stand, and no block of the ground changes as a whole. Far trees are the pager's quads' and Belorgard's own.
##
## Live ground hands its plants over in CELL_M cells (add, remove: float buffers made on workers). When a lens has moved
## REFRESH_M the cells in reach are joined on a worker and swapped in. No player singleton: any number of lenses.

const NEAR_M := 50.0
const NEAR_HIDE := 41.0               # the middle mesh folds away inside this: NEAR_M less the way a lens goes between refills
const MID_M := 152.0
const FAR_HIDE := 128.0               # ... and the far mesh inside this
const REFRESH_M := 6.0
const CELL_M := 32.0
const STRIDE := 12

var bank: RefCounted = null
var focus_fn := Callable()
var stats := {"near": 0, "mid": 0, "kinds": 0, "job_us": 0}
var _cells := {}                       # variant -> {Vector2i: Array[PackedFloat32Array]}
var _nodes := {}                       # variant -> [near row, mid row]; a row is {mi, mm: [a, b], cap: [n, n], on}
var _at: Array[Vector3] = []
var _dirty := false
var _task := -1
var _out := {}


## How a plant stands: turned any way and of its own size, from its place alone, so its collision, its near, middle and
## far meshes agree. `tree`: trees differ more than shrubs.
static func pose(xf: Transform3D, tree: bool) -> Transform3D:
	var kx := int(floor(xf.origin.x * 16.0 + 0.5))
	var kz := int(floor(xf.origin.z * 16.0 + 0.5))
	var turn := NatureDesign.h2(kx, kz, 4111) * TAU
	var k := size_class(xf)
	var sizes: Array = [0.80, 0.90, 1.0, 1.10, 1.24] if tree else [0.82, 0.92, 1.0, 1.10, 1.20]
	return Transform3D(Basis(Vector3.UP, turn) * xf.basis.scaled(Vector3.ONE * float(sizes[k])), xf.origin)


static func size_class(xf: Transform3D) -> int:
	var u := NatureDesign.h2(int(floor(xf.origin.x * 16.0 + 0.5)), int(floor(xf.origin.z * 16.0 + 0.5)), 4113)
	return 0 if u < 0.12 else (1 if u < 0.34 else (2 if u < 0.66 else (3 if u < 0.88 else 4)))


## {cell: buffer} of a list of plants (world transforms). Any thread.
static func packs(list: Array) -> Dictionary:
	var out := {}
	for tx: Transform3D in list:
		var k := Vector2i(int(floor(tx.origin.x / CELL_M)), int(floor(tx.origin.z / CELL_M)))
		if not out.has(k):
			out[k] = PackedFloat32Array()
		var b := tx.basis
		out[k].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, tx.origin.x, b.x.y, b.y.y, b.z.y, tx.origin.y, b.x.z, b.y.z, b.z.z, tx.origin.z]))
	return out


func add(variant: String, cells: Dictionary) -> void:
	if not _cells.has(variant):
		_cells[variant] = {}
	var mine: Dictionary = _cells[variant]
	for k: Vector2i in cells:
		if not mine.has(k):
			mine[k] = []
		(mine[k] as Array).append(cells[k])
	_dirty = true


func remove(variant: String, cells: Dictionary) -> void:
	if not _cells.has(variant):
		return
	var mine: Dictionary = _cells[variant]
	for k: Vector2i in cells:
		if mine.has(k):
			# By value: a block gives back exactly the buffer it handed over.
			(mine[k] as Array).erase(cells[k])
			if (mine[k] as Array).is_empty():
				mine.erase(k)
	_dirty = true


## Every plant in reach stands in its MultiMesh (tools and tests wait on this).
func settled() -> bool:
	return not _dirty and _task < 0


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(_dt: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_show()
	var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
	if focus.is_empty() or _cells.is_empty():
		return
	var moved := _dirty or focus.size() != _at.size()
	if not moved:
		for i in focus.size():
			if Vector2(focus[i].x - _at[i].x, focus[i].z - _at[i].z).length() > REFRESH_M:
				moved = true
				break
	if not moved:
		return
	_dirty = false
	_at = focus.duplicate()
	var jobs: Array = []                      # [variant, mid buffers, near buffers]
	var half := CELL_M * 0.7072
	for v: String in _cells:
		var mid: Array = []
		var near: Array = []
		var mine: Dictionary = _cells[v]
		for k: Vector2i in mine:
			var c := Vector2((float(k.x) + 0.5) * CELL_M, (float(k.y) + 0.5) * CELL_M)
			var d := INF
			for f in focus:
				d = minf(d, c.distance_to(Vector2(f.x, f.z)))
			if d < MID_M + half:
				mid.append_array(mine[k])
				if d < NEAR_M + half:
					near.append_array(mine[k])
		jobs.append([v, mid, near])
	_out = {}
	_task = WorkerThreadPool.add_task(_fill.bind(jobs, _at.duplicate(), _out), true, "flora field")


func _fill(jobs: Array, at: Array[Vector3], out: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	for j: Array in jobs:
		var mid := PackedFloat32Array()
		for b: PackedFloat32Array in j[1]:
			mid.append_array(b)
		var near := PackedFloat32Array()
		for b2: PackedFloat32Array in j[2]:
			for o in range(0, b2.size(), STRIDE):
				for f in at:
					var dx := b2[o + 3] - f.x
					var dz := b2[o + 11] - f.z
					if dx * dx + dz * dz < NEAR_M * NEAR_M:
						near.append_array(b2.slice(o, o + STRIDE))
						break
		out[j[0]] = [near, mid]
	stats["job_us"] = Time.get_ticks_usec() - t0


func _show() -> void:
	var sums := [0, 0]
	for v: String in _out:
		if not _nodes.has(v):
			if bank.call(&"mesh_of", v) == null:
				continue
			_nodes[v] = [_node(v, 0), _node(v, 1)]
		for lev in 2:
			var row: Dictionary = _nodes[v][lev]
			var buf: PackedFloat32Array = _out[v][lev]
			var n := buf.size() / STRIDE
			var mi: MultiMeshInstance3D = row["mi"]
			sums[lev] += n
			if n == 0:
				mi.visible = false
				continue
			var side := 1 - int(row["on"])
			var mm: MultiMesh = row["mm"][side]
			if int(row["cap"][side]) < n:
				row["cap"][side] = (n + n / 3 + 31) / 32 * 32
				mm.instance_count = row["cap"][side]
			buf.resize(mm.instance_count * STRIDE)
			mm.visible_instance_count = n
			mm.buffer = buf
			mi.multimesh = mm
			mi.visible = true
			row["on"] = side
	stats["near"] = sums[0]
	stats["mid"] = sums[1]
	stats["kinds"] = _nodes.size()
	_out = {}


func _node(v: String, lev: int) -> Dictionary:
	var tree := bool(bank.call(&"is_tree", v))
	var mesh: Mesh = bank.call(&"shadow_mesh_of", v) if lev == 0 else bank.call(&"mesh_of", v)
	var mms: Array = []
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 1200, 8000))
		mms.append(mm)
	var mi := MultiMeshInstance3D.new()
	mi.name = "%s_%s" % [v, "near" if lev == 0 else "mid"]
	mi.multimesh = mms[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lev == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.set_instance_shader_parameter(&"tree_like", 1.0 if tree else 0.0)
	if lev == 1:
		mi.set_instance_shader_parameter(&"lod_hide", Vector2(NEAR_HIDE, 0.0))
	return {"mi": mi, "mm": mms, "cap": [0, 0], "on": 0}
