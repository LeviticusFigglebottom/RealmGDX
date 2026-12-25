class_name FloraField
extends Node3D
## Every tree, shrub and stone near the players as whole-world MultiMeshes: per variant one of its near mesh (every
## leaf, within NEAR_M of a lens) and one of its middle mesh (to MID_M), and per kind of outline one that throws the shade. Each plant changes level by
## its own distance in nature_tree.gdshader (`lod_hide`), so a level is one draw call a variant wherever the players
## stand, and no block of the ground changes as a whole. Far trees are the pager's quads' and Belorgard's own.
##
## Live ground hands its plants over in CELL_M cells (add, remove: float buffers made on workers). When a lens has moved
## REFRESH_M the cells in reach are joined on a worker and swapped in. No player singleton: any number of lenses.

const NEAR_M := 50.0
const NEAR_HIDE := 41.0               # the middle mesh folds away inside this: NEAR_M less the way a lens goes between refills
const MID_M := 152.0
const UNDER_M := 96.0                 # shrubs and stones are drawn to here
const FAR_HIDE := 128.0               # ... and the far mesh inside this
const REFRESH_M := 6.0
const CELL_M := 32.0
const SHADE_M := 84.0                # trees throw shade this near a lens: a wood is dark inside as far as one sees into it
## How far each level reaches at Low, Medium, High and Ultra (GraphicsQuality): the same trees at every preset, the finer meshes and
## the shade nearer the eye on a weaker machine.
const REACH := [0.55, 0.78, 1.0, 1.15]
const SHADE := "~shade"                # a shadows-only node: one near mesh throws the shade of every look-alike (data `far_as`)
const STRIDE := 12
const FAR_SHOW_FLOATS := 60000         # far trees written in one frame, at most (or one set)
const FAR_STRIDE := 20                 # a far tree: its transform, its tint, its autumn

var bank: RefCounted = null
var focus_fn := Callable()
var stats := {"near": 0, "mid": 0, "kinds": 0, "job_us": 0}
var _cells := {}                       # variant -> {Vector2i: Array[PackedFloat32Array]}
var _nodes := {}                       # variant -> [near row, mid row]; a row is {mi, mm: [a, b], cap: [n, n], on}
var _at: Array[Vector3] = []
var reach_k := 1.0                     # REACH of the preset in force
var _dirty := false
var _task := -1
var _out := {}
var _gone := {}                         # cell -> {spot: true}: plants taken away (tree_stock.gd), left out of every set drawn
var _far := {}                         # species -> {quad: buffer}
var _far_shape := {}                   # species -> [outline, size, tint]
var _far_dirty := {}                   # [outline, tile] -> true
var _far_nodes := {}                   # [outline, tile] -> MultiMeshInstance3D
var far_tile_m := 512.0                # the far woods are drawn in squares of this side, so what lies behind the lens is not drawn; 0: whole
var _far_task := -1
var _far_out := {}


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


## The 1/16 m place a plant stands on: its name in the world.
static func spot(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor(x * 16.0 + 0.5)), int(floor(z * 16.0 + 0.5)))


## The plant at `at` (spot) is drawn no more, near or far, on whatever page it comes; `on` false: it is drawn again.
func leave_out(at: Vector2i, on: bool) -> void:
	var k := Vector2i(int(floor(float(at.x) / 16.0 / CELL_M)), int(floor(float(at.y) / 16.0 / CELL_M)))
	var now := _gone.duplicate(true)               # the workers read the old one
	if not now.has(k):
		now[k] = {}
	if on:
		now[k][at] = true
	else:
		(now[k] as Dictionary).erase(at)
	if (now[k] as Dictionary).is_empty():
		now.erase(k)
	_gone = now
	_dirty = true
	var quad := Vector2i(int(floor(float(at.x) / 16.0 / 128.0)) * 128, int(floor(float(at.y) / 16.0 / 128.0)) * 128)
	for id: Array in _far_nodes:
		if id[1] == _tile_of(quad) or (id[1] == _tile_of(Vector2i.ZERO) and maxi(absi(at.x), absi(at.y)) <= 256 * 16):
			_far_dirty[id] = true


## The buffers of a cell without the plants taken away.
func _left(list: Array, k: Vector2i) -> Array:
	return list if not _gone.has(k) else list.map(func(b: PackedFloat32Array) -> PackedFloat32Array: return without(b, _gone))


static func without(b: PackedFloat32Array, gone: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for o in range(0, b.size(), STRIDE):
		var k := Vector2i(int(floor(b[o + 3] / CELL_M)), int(floor(b[o + 11] / CELL_M)))
		if not gone.has(k) or not (gone[k] as Dictionary).has(spot(b[o + 3], b[o + 11])):
			out.append_array(b.slice(o, o + STRIDE))
	return out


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


## The far trees of one quad (or of Belorgard), by species: joined to every other quad's, and species of one outline to each
## other (bank.far_shape_of), each tree with its own kind's colour and autumn. A far tree is 100 to 300 triangles and the country
## has some sixty thousand: an outline is one draw call a square of far_tile_m, and the squares out of view cost nothing.
## `key` names the quad when it goes (remove_far).
func add_far(key: Vector2i, by_species: Dictionary) -> void:
	for sp: String in by_species:
		if not _far.has(sp):
			_far[sp] = {}
			_far_shape[sp] = bank.call(&"far_shape_of", sp)
		_far[sp][key] = by_species[sp]
		_far_dirty[[_far_shape[sp][0], _tile_of(key)]] = true


func remove_far(key: Vector2i, by_species: Dictionary) -> void:
	for sp: String in by_species:
		if _far.has(sp):
			(_far[sp] as Dictionary).erase(key)
			_far_dirty[[_far_shape[sp][0], _tile_of(key)]] = true


## The square a quad's far trees are drawn with. Belorgard (key 0, 0: its trees lie round the middle) is one of its own.
func _tile_of(key: Vector2i) -> Vector2i:
	if far_tile_m <= 0.0 or key == Vector2i.ZERO:
		return Vector2i(9999, 9999)
	return Vector2i(int(floor(float(key.x) / far_tile_m)), int(floor(float(key.y) / far_tile_m)))


## Every far tree given to it is drawn: an outline comes a frame, once its worker has joined it.
func far_settled() -> bool:
	return _far_task < 0 and _far_out.is_empty() and _far_dirty.is_empty()


func _far_step() -> void:
	if _far_task >= 0:
		if not WorkerThreadPool.is_task_completed(_far_task):
			return
		WorkerThreadPool.wait_for_task_completion(_far_task)
		_far_task = -1
	if not _far_out.is_empty():
		# A few thousand trees a frame, each set in a MultiMesh of its own size.
		var floats := 0
		while not _far_out.is_empty() and floats < FAR_SHOW_FLOATS:
			var id: Array = _far_out.keys()[0]
			floats += _far_show(id, _far_out[id][0], _far_out[id][1], _far_out[id][2])
			_far_out.erase(id)
		return
	if _far_dirty.is_empty():
		return
	var jobs: Array = []                      # [[outline, tile], [[quads' buffers, size, tint, autumn] a species]]
	for id2: Array in _far_dirty:
		var rows: Array = []
		for sp: String in _far:
			if _far_shape[sp][0] == id2[0]:
				var mine: Array = []
				for q: Vector2i in _far[sp]:
					if _tile_of(q) == id2[1]:
						mine.append(_far[sp][q])
				if not mine.is_empty():
					rows.append([mine, _far_shape[sp][1], _far_shape[sp][2], bank.call(&"autumn_of", sp)])
		jobs.append([id2, rows])
	_far_dirty = {}
	_far_out = {}
	var gone := _gone
	_far_task = WorkerThreadPool.add_task(func() -> void:
		var out := {}
		for j: Array in jobs:
			if not gone.is_empty():
				for r: Array in j[1]:
					r[0] = (r[0] as Array).map(func(b: PackedFloat32Array) -> PackedFloat32Array: return without(b, gone))
			var buf := _join_far(j[1])
			out[j[0]] = [buf, _far_box(buf), _far_size(buf)]
		_far_out = out, false, "far trees")


## One set of far trees on show; returns how many floats were written.
func _far_show(id: Array, buf: PackedFloat32Array, box: AABB, size: float) -> int:
	var mi: MultiMeshInstance3D = _far_nodes.get(id)
	if buf.is_empty():
		if mi != null:
			mi.visible = false
			mi.multimesh = MultiMesh.new()
		return 0
	if mi == null:
		mi = MultiMeshInstance3D.new()
		mi.name = "FarTrees_%s_%d_%d" % [id[0], id[1].x, id[1].y]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.set_instance_shader_parameter(&"lod_hide", Vector2(FAR_HIDE * reach_k, 0.0))
		mi.set_instance_shader_parameter(&"autumn", Vector4(0.0, 0.0, 0.0, -2.0))       # each tree brings its own
		_far_nodes[id] = mi
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = bank.call(&"far_mesh_of", id[0])
	mm.instance_count = buf.size() / FAR_STRIDE
	mm.buffer = buf
	# The feet's box, wider by the largest tree of the set and a metre of wind.
	var tree := mm.mesh.get_aabb()
	var most := tree.position.abs().max((tree.position + tree.size).abs()).length() * size + 1.0
	mm.custom_aabb = box.grow(most)
	mi.multimesh = mm
	mi.visible = true
	return buf.size()


## How much larger than its mesh the largest tree of a set is. Any thread.
static func _far_size(b: PackedFloat32Array) -> float:
	var most := 0.0
	for o in range(0, b.size(), FAR_STRIDE):
		for c in 3:
			most = maxf(most, Vector3(b[o + c], b[o + 4 + c], b[o + 8 + c]).length_squared())
	return sqrt(most)


## The box of the feet of a set of far trees. Any thread.
static func _far_box(b: PackedFloat32Array) -> AABB:
	if b.is_empty():
		return AABB()
	var lo := Vector3(b[3], b[7], b[11])
	var hi := lo
	for o in range(0, b.size(), FAR_STRIDE):
		var p := Vector3(b[o + 3], b[o + 7], b[o + 11])
		lo = lo.min(p)
		hi = hi.max(p)
	return AABB(lo, hi - lo)


## The far trees of one outline as one buffer: transform, tint, autumn. Any thread.
static func _join_far(rows: Array) -> PackedFloat32Array:
	var n := 0
	for r: Array in rows:
		for p: PackedFloat32Array in r[0]:
			n += int(float(p.size()) / float(STRIDE))
	var b := PackedFloat32Array()
	b.resize(n * FAR_STRIDE)
	var w := 0
	for r: Array in rows:
		var k := float(r[1])
		var t: Color = r[2]
		var a: Color = r[3]
		for p: PackedFloat32Array in r[0]:
			for o in range(0, p.size(), STRIDE):
				for c in STRIDE:
					b[w + c] = p[o + c] * (1.0 if posmod(c, 4) == 3 else k)
				b[w + 12] = t.r
				b[w + 13] = t.g
				b[w + 14] = t.b
				b[w + 15] = 1.0
				b[w + 16] = a.r
				b[w + 17] = a.g
				b[w + 18] = a.b
				b[w + 19] = a.a
				w += FAR_STRIDE
	return b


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


var _bare := {}                       # lane DG: columns whose ground was dug (GroundCarpet.clear_ground)

## Lane DG: undergrowth over dug columns is not drawn. The packs stay as the blocks handed them over (`remove` finds them
## by value); they are thinned on the way to the MultiMeshes. Trees stay: nobody may dig at their foot.
func clear_ground(cols: Dictionary) -> void:
	_bare = cols.duplicate()
	_dirty = true


func _thinned(packs_of: Array, k: Vector2i, at: Dictionary) -> Array:
	return packs_of.map(func(b: PackedFloat32Array) -> PackedFloat32Array: return GroundCarpet.thin(b, STRIDE, _bare)) if at.has(k) else packs_of


## Every plant in reach stands in its MultiMesh (tools and tests wait on this).
func settled() -> bool:
	return not _dirty and _task < 0 and _far_task < 0 and _far_dirty.is_empty() and _far_out.is_empty()


## True when the trees round `p` stand in their MultiMeshes, or no lens is near it (see GroundCarpet.stands_at).
func stands_at(p: Vector3) -> bool:
	var focus: Array = focus_fn.call() if focus_fn.is_valid() else []
	if not focus.any(func(f: Vector3) -> bool: return Vector2(f.x - p.x, f.z - p.z).length() < 40.0):
		return true
	return _task < 0 and _at.any(func(f: Vector3) -> bool: return Vector2(f.x - p.x, f.z - p.z).length() < 40.0)


func _exit_tree() -> void:
	if _far_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_far_task)
		_far_task = -1
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_dirty = true                            # parked with a refill under way: ask again on coming back


func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_far_step()
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:333")
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_show()
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:339")
	var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:340")
	if focus.is_empty() or _cells.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:342")
	var rk: float = REACH[clampi(GraphicsQuality.current_preset, 0, 3)]
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:343")
	if rk != reach_k:
		reach_k = rk
		_dirty = true
		for v1: String in _nodes:
			for lev1 in (_nodes[v1] as Array).size():
				if lev1 == 1:
					(_nodes[v1][1]["mi"] as GeometryInstance3D).set_instance_shader_parameter(&"lod_hide", _hide_of(v1))
		for id0: Array in _far_nodes:
			(_far_nodes[id0] as GeometryInstance3D).set_instance_shader_parameter(&"lod_hide", Vector2(FAR_HIDE * rk, 0.0))
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:352")
	var moved := _dirty or focus.size() != _at.size()
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:353")
	if not moved:
		for i in focus.size():
			if Vector2(focus[i].x - _at[i].x, focus[i].z - _at[i].z).length() > REFRESH_M:
				moved = true
				break
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:358")
	if not moved:
		return
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:360")
	_dirty = false
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:361")
	_at = focus.duplicate()
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:362")
	var jobs: Array = []                      # [variant, mid buffers, near buffers]
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:363")
	var half := CELL_M * 0.7072
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:364")
	var dug := {}
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:365")
	for dk: Vector2i in GroundCarpet.cells_of(_bare, CELL_M):
		dug[dk] = true
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:367")
	for v: String in _cells:
		var mid: Array = []
		var near: Array = []
		var mine: Dictionary = _cells[v]
		var tree := bool(bank.call(&"is_tree", v))
		var reach := (MID_M if tree else UNDER_M) * reach_k
		var dusk: Array = []
		for k: Vector2i in mine:
			var c := Vector2((float(k.x) + 0.5) * CELL_M, (float(k.y) + 0.5) * CELL_M)
			var d := INF
			for f in focus:
				d = minf(d, c.distance_to(Vector2(f.x, f.z)))
			if d < reach + half:
				var row := _left(mine[k] if tree else _thinned(mine[k], k, dug), k)   # lane DG: and nothing over dug ground
				mid.append_array(row)
				if d < NEAR_M * reach_k + half:
					near.append_array(row)
				if d < (SHADE_M if tree else NEAR_M) * reach_k + half * 0.3:
					dusk.append_array(row)
		jobs.append([v, mid, near, bank.call(&"shade_of", v), bank.call(&"mid_of", v), dusk])
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:387")
	_out = {}
	zzt = LoadTrace.zz(zzt, "flora_field.gd _process:388")
	_task = WorkerThreadPool.add_task(_fill.bind(jobs, _at.duplicate(), NEAR_M * reach_k, _out), true, "flora field")


func _fill(jobs: Array, at: Array[Vector3], near_m: float, out: Dictionary) -> void:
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
					if dx * dx + dz * dz < near_m * near_m:
						near.append_array(b2.slice(o, o + STRIDE))
						break
		if not out.has(j[0]):
			out[j[0]] = [PackedFloat32Array(), PackedFloat32Array()]
		out[j[0]][0] = near
		var ma: Array = j[4]                       # [variant, size] whose middle mesh stands for this one's
		if not out.has(ma[0]):
			out[ma[0]] = [PackedFloat32Array(), PackedFloat32Array()]
		out[ma[0]][1].append_array(_sized(mid, float(ma[1])))
		var sh: Array = j[3]                       # [caster, size]; [] casts none
		if not sh.is_empty() and not (j[5] as Array).is_empty():
			var shade := PackedFloat32Array()
			for b3: PackedFloat32Array in j[5]:
				shade.append_array(b3)
			var cast := _sized(shade, float(sh[1]))
			var key: String = String(sh[0]) + SHADE
			if not out.has(key):
				out[key] = [PackedFloat32Array()]
			out[key][0].append_array(cast)
	stats["job_us"] = Time.get_ticks_usec() - t0


## Plants made larger or smaller about their feet.
static func _sized(buf: PackedFloat32Array, k: float) -> PackedFloat32Array:
	if is_equal_approx(k, 1.0):
		return buf
	var out := buf.duplicate()
	for o in range(0, out.size(), STRIDE):
		for c: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
			out[o + c] *= k
	return out


func _show() -> void:
	var sums := [0, 0]
	for v0: String in _nodes:                  # what nobody near needs any more
		if not _out.has(v0):
			for row0: Dictionary in _nodes[v0]:
				(row0["mi"] as Node3D).visible = false
	for v: String in _out:
		if not _nodes.has(v):
			if bank.call(&"mesh_of", v.trim_suffix(SHADE)) == null:
				continue
			_nodes[v] = [_node(v, 0)] if v.ends_with(SHADE) else [_node(v, 0), _node(v, 1)]
		for lev in (_out[v] as Array).size():
			var row: Dictionary = _nodes[v][lev]
			var buf: PackedFloat32Array = _out[v][lev]
			var n := buf.size() / STRIDE
			var mi: MultiMeshInstance3D = row["mi"]
			if not v.ends_with(SHADE):
				sums[lev] += n
			if n == 0:
				mi.visible = false
				continue
			var side := 1 - int(row["on"])
			var mm: MultiMesh = row["mm"][side]
			if int(row["cap"][side]) < n:
				row["cap"][side] = (n + n / 3 + 31) / 32 * 32
				mm.instance_count = row["cap"][side]
			mm.custom_aabb = _box((SHADE_M + CELL_M if v.ends_with(SHADE) else NEAR_M) + 12.0 if lev == 0 else MID_M + CELL_M + 12.0)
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


func _hide_of(v: String) -> Vector2:
	return Vector2(NEAR_HIDE * reach_k - (0.0 if reach_k >= 1.0 else REFRESH_M * (1.0 - reach_k)), 0.0 if bool(bank.call(&"is_tree", v)) else UNDER_M * reach_k)


func _autumn(sp: String) -> Vector4:
	var c: Color = bank.call(&"autumn_of", sp)
	return Vector4(c.r, c.g, c.b, c.a)


func _node(v: String, lev: int) -> Dictionary:
	var shade := v.ends_with(SHADE)
	var sp := v.trim_suffix(SHADE)
	var tree := bool(bank.call(&"is_tree", sp))
	# The middle mesh throws the shade: the same boughs in fewer, larger leaves, a quarter of the near one's triangles.
	var mesh: Mesh = bank.call(&"shadow_mesh_of", sp) if lev == 0 and not shade else bank.call(&"mesh_of", sp)
	var mms: Array = []
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mms.append(mm)
	var mi := MultiMeshInstance3D.new()
	mi.name = v.replace("~", "_") if shade else "%s_%s" % [v, "near" if lev == 0 else "mid"]
	mi.multimesh = mms[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.set_instance_shader_parameter(&"tree_like", 1.0 if tree else 0.0)
	mi.set_instance_shader_parameter(&"autumn", _autumn(sp))
	if lev == 1:
		mi.set_instance_shader_parameter(&"lod_hide", _hide_of(sp))
	return {"mi": mi, "mm": mms, "cap": [0, 0], "on": 0}


## The box of what a level holds: about the lenses, so a cascade or a view that sees none of it does not draw it.
func _box(reach: float) -> AABB:
	var out := AABB()
	for i in _at.size():
		var b := AABB(_at[i] - Vector3(reach, 90.0, reach), Vector3(reach * 2.0, 180.0, reach * 2.0))
		out = b if i == 0 else out.merge(b)
	return out
