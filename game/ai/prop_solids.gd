class_name PropSolids
extends RefCounted
## What of a voxel model stands in a walker's way (lane prod-motion): simple boxes over the cells between the floor and a
## head's height, each only as high and as low as its cells, so a tent's cloth, poles and pegs block and its mouth stays
## free, a hut's roof is walked under and a mound's mouth is walked into. Low cells (straw, a sill, a beam to step over)
## block nobody, and neither does rope. Worked out once per model; the shapes are shared by every place it stands.

const S := AiVoxelModels.S
const STEP_M := 0.32              # what rises no higher than this is stepped over
const HEAD_M := 1.85              # what hangs higher is walked under
const HOW := [[1, 2], [2, 2], [4, 4], [4, 8]]     # voxels a column, and the steps its height is rounded up in
const MOST := 110
const GAP := 6                    # voxels of air that part one column into two boxes (a table under an awning)

const WAYS_IN: Array[String] = ["camp_tent", "barrow_mouth", "mine_mouth"]      # with a way in, in the middle of the front

static var _boxes: Dictionary = {}        # op_lint: static ok, "model@scale" -> Array[AABB]; main thread only (a worker's call of `on` or `boxes` is another class's: the name alone)
static var _shapes: Dictionary = {}       # op_lint: static ok, "model@scale" -> Array[BoxShape3D]; as _boxes


## The boxes of `model` drawn at `scale` (1 = its own size), in the model's own frame, metres as drawn.
static func boxes(model: String, scale := 1.0) -> Array[AABB]:
	var _qt := ValleyLife.QB()
	var _qr: Array[AABB] = boxes_q20(model, scale)
	ValleyLife.QE("prop_solids.boxes", _qt)
	return _qr


static func boxes_q20(model: String, scale := 1.0) -> Array[AABB]:
	var key := "%s@%.2f" % [model, scale]
	if not _boxes.has(key):
		var out: Array[AABB] = []
		for how: Array in HOW:                     # the finest that stays simple; the last is a mound's, in broad terraces
			out = _work(model, scale, how[0], how[1])
			if out.size() <= MOST:
				break
		_boxes[key] = out
	return _boxes[key]


## A static body on the world layer with the boxes of every part: [{model, xf}], as AiVoxelModels.merged takes them.
static func body(parts: Array, scale := 1.0, body_name := "Solid") -> StaticBody3D:
	var _qt := ValleyLife.QB()
	var _qr: StaticBody3D = body_q20(parts, scale, body_name)
	ValleyLife.QE("prop_solids.body", _qt)
	return _qr


static func body_q20(parts: Array, scale := 1.0, body_name := "Solid") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = body_name
	b.collision_layer = 1
	b.collision_mask = 0
	for p: Dictionary in parts:
		var model := String(p["model"])
		var list := boxes(model, scale)
		var key := "%s@%.2f" % [model, scale]
		if not _shapes.has(key):
			var made: Array[BoxShape3D] = []
			for a: AABB in list:
				var s := BoxShape3D.new()
				s.size = a.size
				made.append(s)
			_shapes[key] = made
		var xf: Transform3D = p["xf"]
		xf.origin *= scale
		for i in list.size():
			var cs := CollisionShape3D.new()
			cs.shape = (_shapes[key] as Array[BoxShape3D])[i]
			cs.transform = Transform3D(xf.basis, xf * list[i].get_center())
			b.add_child(cs)
	var foot := Rect2()
	for p: Dictionary in parts:
		var pxf: Transform3D = p["xf"]
		pxf.origin *= scale
		for a: AABB in boxes(String(p["model"]), scale):
			var w := pxf * a
			var r := Rect2(w.position.x, w.position.z, w.size.x, w.size.z)
			foot = r if foot.size == Vector2.ZERO else foot.merge(r)
	var way_in := parts.size() == 1 and String(parts[0]["model"]) in WAYS_IN
	if foot.size != Vector2.ZERO:                 # and whoever walks without physics goes round it
		b.tree_entered.connect(func() -> void: WalkRound.stand(b, foot, way_in))
		b.tree_exiting.connect(WalkRound.gone.bind(b.get_instance_id()))
	return b


## The body of one model standing at `at`, a child of the node that draws it (which may be drawn at a scale).
static func on(node: Node3D, model: String, scale := 1.0) -> StaticBody3D:
	var _qt := ValleyLife.QB()
	var _qr: StaticBody3D = on_q20(node, model, scale)
	ValleyLife.QE("prop_solids.on", _qt)
	return _qr


static func on_q20(node: Node3D, model: String, scale := 1.0) -> StaticBody3D:
	var b := body([{"model": model, "xf": Transform3D.IDENTITY}], scale)
	if scale != 1.0:
		b.scale = Vector3.ONE / scale
	node.add_child(b)
	return b


## The model's rope materials: a tent's guys give way to whoever brushes them.
static func rope_of(m: Dictionary) -> Array[int]:
	var _qt := ValleyLife.QB()
	var _qr: Array[int] = rope_of_q20(m)
	ValleyLife.QE("prop_solids.rope_of", _qt)
	return _qr


static func rope_of_q20(m: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var mats: Array = m.get("materials", [])
	for i in mats.size():
		if String((mats[i] as Dictionary).get("name", "")).begins_with("rope"):
			out.append(i)
	return out


static func _work(model: String, scale: float, col: int, terrace: int) -> Array[AABB]:
	var _qt := ValleyLife.QB()
	var _qr: Array[AABB] = _work_q20(model, scale, col, terrace)
	ValleyLife.QE("prop_solids._work", _qt)
	return _qr


static func _work_q20(model: String, scale: float, col: int, terrace: int) -> Array[AABB]:
	var m := AiVoxelModels.model(model)
	var out: Array[AABB] = []
	if m.is_empty():
		return out
	var v := AiVoxelModels.voxel_m(m) * scale
	var o: Array = m.get("origin", [0, 0, 0])
	var lo := int(floor(STEP_M / v))                 # the first cell whose top is over a step
	var hi := int(ceil(HEAD_M / v))
	# column -> which heights are filled, as the runs [from, to)
	var filled: Dictionary = {}
	var low: Dictionary = {}                         # columns with cells down at the step: their box goes to the floor
	var rope := rope_of(m)
	for c: Array in AiVoxelModels.cells_of(model):
		if int(c[3]) in rope:
			continue
		var y := int(c[1]) - int(o[1])
		var key := Vector2i(floori(float(int(c[0]) - int(o[0])) / col), floori(float(int(c[2]) - int(o[2])) / col))
		if y < lo or y >= hi:
			if y < lo and y >= lo - 2:
				low[key] = true
			continue
		if not filled.has(key):
			filled[key] = {}
		(filled[key] as Dictionary)[y] = true
	# runs per column, heights in steps of two voxels so that neighbours join
	var runs: Dictionary = {}                        # Vector2i(from, to) -> {column: true}
	for key: Vector2i in filled:
		var ys: Array = (filled[key] as Dictionary).keys()
		ys.sort()
		var from := int(ys[0])
		var last := from
		var parts: Array = []
		for y: int in ys:
			if y - last > GAP:
				parts.append(Vector2i(from, last + 1))
				from = y
			last = y
		parts.append(Vector2i(from, last + 1))
		for i in parts.size():
			var r: Vector2i = parts[i]
			r.x = 0 if i == 0 and (r.x <= lo + 1 and low.has(key)) else r.x - posmod(r.x, 2)
			r.y = mini(hi, int(ceil(r.y / float(terrace))) * terrace)
			if not runs.has(r):
				runs[r] = {}
			(runs[r] as Dictionary)[key] = true
	var spans := runs.keys()
	spans.sort()
	for r: Vector2i in spans:
		var left: Dictionary = runs[r]
		var keys := left.keys()
		keys.sort()
		for k: Vector2i in keys:
			if not left.has(k):
				continue
			var w := _grow(left, k, Vector2i(0, 1), 1)        # along z first (a tent's ridge, a mill's side), then x; or the other way
			var d := _grow(left, k, Vector2i(1, 0), w)
			var d2 := _grow(left, k, Vector2i(1, 0), 1)
			var w2 := _grow(left, k, Vector2i(0, 1), d2)
			if d2 * w2 > w * d:
				w = w2
				d = d2
			for x in d:
				for z in w:
					left.erase(k + Vector2i(x, z))
			out.append(AABB(Vector3(k.x * col, r.x, k.y * col) * v, Vector3(d * col, r.y - r.x, w * col) * v))
	return out


## How far a strip `across` columns wide goes on from `k` along `way` with every column there.
static func _grow(left: Dictionary, k: Vector2i, way: Vector2i, across: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _grow_q20(left, k, way, across)
	ValleyLife.QE("prop_solids._grow", _qt)
	return _qr


static func _grow_q20(left: Dictionary, k: Vector2i, way: Vector2i, across: int) -> int:
	var side := Vector2i(way.y, way.x)
	var n := 0
	while true:
		for i in across:
			if not left.has(k + way * n + side * i):
				return n
		n += 1
	return n
