extends RefCounted
## What people have put up in the valley and what they till, for the plants: none takes root in it or within a metre of it. The site
## plan's field boundaries and dressings, the stock's pens, the spots where the valley's props want to stand, and tilled ground.
## Filled on the main thread before the plants are scattered; `bars` only reads, so any worker may ask it.

const WAY_M := 1.0                    # left free between a plant's foot and the thing
const TREE_M := 0.75                  # half the foot of a stout tree
const SHRUB_M := 0.35
const PIECE_M := 0.36                 # from the middle of a boundary piece (0.5 m square) to its corner
const CELL_M := 8.0

var _field: VoxelTerrainField = null
var _lines := {}                      # Vector2i (CELL_M) -> PackedVector2Array: pieces of fence, wall and hedge
var _things := {}                     # Vector2i (CELL_M) -> Array of [Transform3D (to the thing's own space), half size]


func setup(plan: Object, field: VoxelTerrainField) -> void:
	_field = field
	if plan == null:
		return
	for p: Vector2 in (load("res://world/grammar/voxel_overworld.gd") as GDScript).call(&"rail_spots", plan.get(&"runs"), field):
		_piece(p)
	for run: Dictionary in plan.get(&"runs"):
		if String(run["type"]) == "rail":
			continue                          # it stands in few places of its trail
		var pts: PackedVector2Array = run["pts"]
		for i in pts.size():
			_piece(pts[i])
			if i > 0:
				_piece((pts[i] + pts[i - 1]) * 0.5)


## `rows`: the pens of yard_animals.json; `landmarks`: name -> Vector3.
func add_pens(rows: Array, landmarks: Dictionary) -> void:
	for row: Dictionary in rows:
		var near: Variant = landmarks.get(String(row["near"]), null)
		if not (near is Vector3):
			continue
		var c := Vector2((near as Vector3).x, (near as Vector3).z) + AiData.v2(row.get("offset", [0, 0]))
		var half := AiData.v2(row.get("half", [6, 6]))
		for k in int(half.x * 2.0) + 1:
			_piece(c + Vector2(float(k) - half.x, -half.y))
			_piece(c + Vector2(float(k) - half.x, half.y))
		for k in int(half.y * 2.0) + 1:
			_piece(c + Vector2(-half.x, float(k) - half.y))
			_piece(c + Vector2(half.x, float(k) - half.y))


## A thing of ground size `size` (m) that stands at `xf`, its middle there.
func add_thing(xf: Transform3D, size: Vector2) -> void:
	var entry := [xf.affine_inverse(), size * 0.5]
	var reach := size.length() * 0.5 + WAY_M + TREE_M
	var lo := _cell(xf.origin.x - reach, xf.origin.z - reach)
	var hi := _cell(xf.origin.x + reach, xf.origin.z + reach)
	for i in range(lo.x, hi.x + 1):
		for j in range(lo.y, hi.y + 1):
			var key := Vector2i(i, j)
			if not _things.has(key):
				_things[key] = []
			(_things[key] as Array).append(entry)


## True if a plant at (x, z) would stand in one of these or in the metre round it.
func bars(x: float, z: float, tree: bool) -> bool:
	var way := WAY_M + (TREE_M if tree else SHRUB_M)
	var p := Vector2(x, z)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var q := p + d * way
		var mat: int = _field.mat_at(q.x, q.y)
		if mat == VoxelTerrainField.Mat.SOIL or mat == VoxelTerrainField.Mat.STUBBLE or mat == VoxelTerrainField.Mat.YARD:
			return true
	var at := _cell(x, z)
	var near := (way + PIECE_M) * (way + PIECE_M)
	for i in range(at.x - 1, at.x + 2):
		for j in range(at.y - 1, at.y + 2):
			var line: PackedVector2Array = _lines.get(Vector2i(i, j), PackedVector2Array())
			for q: Vector2 in line:
				if q.distance_squared_to(p) < near:
					return true
	var things: Array = _things.get(at, [])
	for e: Array in things:
		var to: Transform3D = e[0]
		var half: Vector2 = e[1]
		var l := to * Vector3(x, 0.0, z)            # it only turns about its upright
		if absf(l.x) < half.x + way and absf(l.z) < half.y + way:
			return true
	return false


func _piece(p: Vector2) -> void:
	var key := _cell(p.x, p.y)
	var line: PackedVector2Array = _lines.get(key, PackedVector2Array())
	line.append(p)
	_lines[key] = line


static func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor(x / CELL_M)), int(floor(z / CELL_M)))
