class_name FireHeap
extends Node3D
## What a burning house comes down as. The simulation's ash settles in even steps and reads as a neat cone of tiles, as if
## poured; a house falls with its timbers. Charred beams drop out of the roof and stick out of the heap at angles, pieces of
## wall (post, rail, lath and a crust of plaster) and clods break its slope, and where a post of the walls has burnt away its
## broken end is left standing. Drawn only: nothing is put into the simulation, so what counts as lost is what is lost.
##   worker: meshes() and posts(region) once, look(region) after each step (a few columns at a time)
##   main  : show_heap(what look() gave)

const PLACES := 240               # places tried over the site, each with its own piece
const PER_STEP := 10              # columns read per step
const MIX := [0, 2, 1, 2, 0, 2, 2]     # which place holds what, by turns: 0 a beam, 1 a piece of wall, 2 clods and boards
const DEEP := 3                   # cells of ash a piece needs under it
const HIGH := 60                  # cells above the site's floor a heap is looked for in: under the roof, not on it
const POSTS := 12                 # broken ends of the walls' posts
const POST_APART := 11            # cells between two of them
const KINDS := 16                 # four each: beams, pieces of wall, clods, posts
const FALL_S := 0.55
const FALL_M := 2.4

var _mm: Array[MultiMesh] = []
var _pieces := {}                 # place -> {kind, slot, basis, at, age}
var _used := PackedInt32Array()
var _falling := {}                # place -> true


static func _h(i: int, k: int) -> float:
	return clampf(float(VoxelVolume.hash3(i, k, 7717)), 0.0, 0.9999)


## Beams, pieces of wall, clods and post ends, four of each, in charred voxels.
static func meshes() -> Array:
	var out: Array = []
	var shades: Array[String] = ["#241e1b", "#17120f", "#332822", "#47403a", "#5a5048", "#8a7f70"]
	for i: int in KINDS:
		var v := VoxelVolume.new()
		var dims := Vector3i(72, 40, 16)
		v.create(dims)
		for s: int in shades.size():
			v.set_palette_entry(s + 1, Color.from_string(shades[s], Color.BLACK).srgb_to_linear(), 0.0, 0.0)
		var from := Vector3(-8.0, -8.0, -8.0)
		if i < 4:
			_beam(v, i, 38 + 8 * i)
		elif i < 8:
			_panel(v, i)
			from = Vector3(-20.0, -3.0, -8.0)
		elif i < 10:
			_clod(v, i)
		elif i < 12:
			_boards(v, i)
			from = Vector3(-16.0, -5.0, -8.0)
		else:
			_post(v, i)
			from = Vector3(-8.0, -2.0, -8.0)
		out.append(v.build_mesh(Vector2i.ZERO, Vector2i(dims.x, dims.z), 1.0 / 16.0, from))
	return out


## Along x: 2.4 to 3.9 m, five voxels thick, eaten thin and split towards its far end.
static func _beam(v: VoxelVolume, i: int, n: int) -> void:
	for x: int in n:
		var far: float = float(x) / float(n)
		var t: int = 5 if far < 0.45 else (4 if far < 0.8 else 3)
		for y: int in t:
			for z: int in t:
				var edge: int = int(y == 0 or y == t - 1) + int(z == 0 or z == t - 1)
				var r: float = _h((x >> 1) * 31 + y * 7 + z, i + 50)
				if edge == 2 and r < 0.10 + 0.30 * far:
					continue
				if x > n - 9 and _h(y * 5 + z, i + 60) * 9.0 < float(x - n + 9):
					continue                             # its end is splinters of different lengths
				v.set_voxel(x, y + 6, z + 6, 1 + int(_h((x >> 2) + z * 5 + y * 11, i + 90) * 2.99))


## A piece of a wall fallen in one: a post, a rail across it, lath and plaster in the corner between, its edge torn.
static func _panel(v: VoxelVolume, i: int) -> void:
	var w: int = 22 + 4 * (i & 3)
	var h: int = 18 + 5 * ((i + 1) & 3)
	var post_x: int = 5 + int(_h(i, 5) * 6.0)
	var rail_y: int = 6 + int(_h(i, 6) * 6.0)
	for x: int in w:
		for y: int in h:
			var torn: float = _h(x >> 1, i + 20) * 7.0
			var side: float = _h(y >> 1, i + 21) * 5.0
			var post: bool = x >= post_x and x < post_x + 4 and float(y) < float(h) - torn * 0.4
			var rail: bool = y >= rail_y and y < rail_y + 3 and float(x) > side and float(x) < float(w) - side
			if post or rail:
				for z: int in 4:
					v.set_voxel(x, y, z + 6, 1 + int(_h((x >> 1) * 3 + (y >> 2) * 17 + z, i + 30) * 2.99))
			elif float(y) < float(h) - 4.0 - torn and float(x) > side + 2.0 and float(x) < float(w) - side - 3.0 and _h((x >> 1) + (y >> 1) * 37, i + 31) > 0.14:
				var soot: float = float(y) / float(h) + (_h((x >> 2) + (y >> 2) * 19, i + 33) - 0.5) * 0.7
				v.set_voxel(x, y, 7, 6 if soot < 0.12 else (5 if soot < 0.35 else 4))
				v.set_voxel(x, y, 8, 3)


## Boards and laths fallen across each other, lying on the slope: long level lines that are not the ash's own steps.
static func _boards(v: VoxelVolume, i: int) -> void:
	for b: int in 5:
		var n: int = 18 + int(_h(b, i + 11) * 16.0)
		var lean: float = (_h(b, i + 12) - 0.5) * 0.7
		var z0: float = 3.0 + _h(b, i + 13) * 9.0
		var y0: int = 4 + b
		for x: int in n:
			if x > n - 5 and _h(x + b * 9, i + 14) < 0.5:
				continue
			for w: int in (2 if b > 2 else 3):
				var z: int = clampi(int(z0 + lean * float(x - n / 2.0)) + w, 0, 15)
				v.set_voxel(x + int(_h(b, i + 15) * 8.0), y0, z, 1 + int(_h((x >> 2) + b * 7, i + 16) * 3.99))


static func _clod(v: VoxelVolume, i: int) -> void:
	var c := Vector3(8.0, 6.0, 8.0)
	var half := Vector3(4.0 + _h(i, 1) * 3.5, 2.6 + _h(i, 2) * 2.6, 3.6 + _h(i, 3) * 3.2)
	for x: int in 16:
		for y: int in 14:
			for z: int in 16:
				var d: Vector3 = (Vector3(x, y, z) - c) / half
				if d.length() + (_h((x >> 1) + 17 * (y >> 1) + 331 * (z >> 1), i) - 0.5) * 0.7 < 1.0:
					v.set_voxel(x, y, z, 1 + int(_h((x >> 1) + z * 3 + y * 11, i + 9) * 4.4))


## Upright: 0.6 to 1.6 m of a post, burnt to a point on one side.
static func _post(v: VoxelVolume, i: int) -> void:
	var n: int = 11 + 5 * (i & 3)
	for y: int in n + 6:
		for x: int in 5:
			for z: int in 5:
				var top: float = float(n) + 6.0 * _h(x * 5 + z, i + 70) - 1.3 * float(x if (i & 1) == 0 else z)
				if float(y) < top and not ((x == 0 or x == 4) and (z == 0 or z == 4) and _h(y >> 1, i + x + z) < 0.35):
					v.set_voxel(x + 6, y, z + 6, 1 + int(_h((y >> 2) + x * 5 + z * 11, i + 40) * 2.99))


## Worker, once, on the whole house: where the timbers of its walls stand: PackedVector3Array of their feet (cells).
static func posts(r: MatterRegion) -> PackedVector3Array:
	var out := PackedVector3Array()
	var wood: int = int(r.ids.get("wood", -1))
	if wood < 0:
		return out
	var found := PackedVector3Array()
	for x: int in range(2, r.size.x - 2, 2):
		for z: int in range(2, r.size.z - 2, 2):
			var run := 0
			for y: int in range(1, mini(46, r.size.y)):
				var m: int = r.sim.get_cell(Vector3i(x, y, z))
				if m == wood:
					run += 1
					if run == 24:
						found.append(Vector3(x, y - 23, z))
						break
				elif run > 0:
					break                            # (a floor, a chest: not a timber of the wall)
	var order: Array[int] = []
	for i: int in found.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _h(a, 31) < _h(b, 31))
	for i2: int in order:
		var near := false
		for p: Vector3 in out:
			near = near or Vector2(p.x - found[i2].x, p.z - found[i2].z).length() < float(POST_APART)
		if not near:
			out.append(found[i2])
			if out.size() >= POSTS:
				break
	return out


## Worker, right after a step: how deep the ash lies at the next few places, and which posts are burnt through:
## {place: [top (region metres), cells of ash]}, posts from PLACES on.
static func look(r: MatterRegion) -> Dictionary:
	var out := {}
	if not r.has_meta(&"heap_ids"):
		var ids: Dictionary[int, bool] = {}
		for n: String in ["ash", "rubble", "char"]:
			ids[int(r.ids.get(n, -1))] = true       # (the simulation's ids, not the registry's order)
		r.set_meta(&"heap_ids", ids)
	var ash: Dictionary[int, bool] = r.get_meta(&"heap_ids")
	var feet: PackedVector3Array = r.get_meta(&"heap_posts", PackedVector3Array())
	var all: int = PLACES + feet.size()
	var at: int = int(r.get_meta(&"heap_at", 0))
	var wood: int = int(r.ids.get("wood", -1))
	for k: int in PER_STEP:
		var i: int = posmod(at + k, all)
		if i >= PLACES:
			var f: Vector3 = feet[i - PLACES]
			var burnt := true
			for up: int in [9, 14, 20]:
				var cell: int = int(r.sim.get_cell(Vector3i(f) + Vector3i(0, up, 0)))
				burnt = burnt and cell != wood
			out[i] = [r.cell_to_world(f), DEEP if burnt else 0]
			continue
		# (evenly strewn: beams, pieces of wall and clods each over the whole site, whatever their number)
		var x: int = int((0.02 + 0.96 * fposmod(0.5 + 0.7548776662 * float(i), 1.0)) * float(r.size.x))
		var z: int = int((0.02 + 0.96 * fposmod(0.5 + 0.5698402910 * float(i), 1.0)) * float(r.size.z))
		var top := 0
		var deep := 0
		var run := 0
		for y: int in mini(HIGH, r.size.y):         # the highest layer of ash that is DEEP or more, from the ground up
			var m: int = r.sim.get_cell(Vector3i(x, y, z))
			if ash.has(m):
				run += 1
				if run >= DEEP:
					top = y
					deep = run
			else:
				run = 0
		out[i] = [r.cell_to_world(Vector3(x, top, z)), deep]
	r.set_meta(&"heap_at", posmod(at + PER_STEP, all))
	return out


func setup(mat: Material, built: Array) -> FireHeap:
	for i in built.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = built[i]
		mm.instance_count = 48
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		add_child(n)
		_mm.append(mm)
	_used.resize(built.size())
	set_process(false)
	return self


func show_heap(seen: Dictionary) -> void:
	for i: int in seen:
		var deep := int(seen[i][1])
		var at: Vector3 = seen[i][0]
		var p: Dictionary = _pieces.get(i, {})
		if p.is_empty():
			if deep < DEEP or _mm.is_empty():
				continue
			p = _new_piece(i)
			if p.is_empty():
				continue
			p.at = at
			_pieces[i] = p
			_falling[i] = true
			set_process(true)
		elif (p.at as Vector3).distance_squared_to(at) > 0.0001 and deep >= DEEP:
			p.at = at
		_put(p, float(p.age))


func _new_piece(i: int) -> Dictionary:
	var group := 3 if i >= PLACES else int(MIX[i % MIX.size()])
	var kind := group * 4 + (i / MIX.size() + i) % 4
	var slot := _used[kind]
	if slot >= _mm[kind].instance_count:
		return {}
	_used[kind] = slot + 1
	var turn := _h(i, 22) * TAU
	var tilt := Vector3.ZERO
	match group:
		0: tilt = Vector3((_h(i, 21) - 0.5) * 0.6, turn, 0.30 + 0.85 * _h(i, 23))        # leans out of the heap, its thick end in it
		1: tilt = Vector3(-0.35 - 0.85 * _h(i, 21), turn, (_h(i, 23) - 0.5) * 0.7)       # leans back on it
		2: tilt = Vector3((_h(i, 21) - 0.5) * 0.8, turn, (_h(i, 23) - 0.5) * 0.8)
		3: tilt = Vector3((_h(i, 21) - 0.5) * 0.26, 0.0, (_h(i, 23) - 0.5) * 0.26)
	return {kind = kind, slot = slot, basis = Basis.from_euler(tilt), at = Vector3.ZERO, age = FALL_S if group >= 2 else 0.0}


## The beams and the pieces of wall come down from where the roof was; clods and post ends are there when the fire shows them.
func _put(p: Dictionary, age: float) -> void:
	var t := clampf(age / FALL_S, 0.0, 1.0)
	var mm := _mm[int(p.kind)]
	var b: Basis = p.basis
	mm.set_instance_transform(int(p.slot), Transform3D(b.rotated(Vector3.UP, (1.0 - t) * 0.5), (p.at as Vector3) + Vector3(0.0, (1.0 - t * t) * FALL_M, 0.0)))
	mm.visible_instance_count = _used[int(p.kind)]


func _process(delta: float) -> void:
	for i: int in _falling.keys():
		var p: Dictionary = _pieces[i]
		p.age = float(p.age) + delta
		_put(p, float(p.age))
		if float(p.age) >= FALL_S:
			_falling.erase(i)
	if _falling.is_empty():
		set_process(false)


## How many pieces lie there (tests).
func count() -> int:
	return _pieces.size()
