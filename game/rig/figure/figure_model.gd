class_name FigureModel
extends RefCounted
## The drawn body of one person (FigureSculpt) at the distances a camera sees it from, for VoxelRig.
##
## Two meshes per render-layer group, each one surface with RigBake's one material (so one draw call):
##   base  cells of 1/32 m, with 1/16 m cells as a mesh LOD for far away. Everybody has it.
##   full  cells of 1/64 m with the interchangeable faces, and the base mesh's cells as LODs. Made when a camera comes
##         near (NEAR_M) and dropped when it leaves; since the full mesh already shows its 1/32 m LOD at that range,
##         the swap changes nothing on screen.
## The engine picks LODs per camera from the size on screen, so split screen, zoom and shadows look after themselves.
##
## Everything here may run on a worker thread: CrowdRigFactory prepares people's models with their descriptions, and
## VoxelRig asks for the rest through Job.

const NEAR_M := 17.0               # a full mesh is asked for inside this
const DROP_M := 26.0               # and let go outside this
## Mesh LOD "edge lengths": the engine shows a LOD once this many metres are smaller than a pixel. At 1080p and a
## 75 degree view the 1/32 m cells take over at about 14 m and the 1/16 m ones at about 32 m.
const EDGE_HALF := 0.020
const EDGE_UNIT := 0.046
const GONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, 0.5, 0.0))   # where a hand that is not showing is

## Off: every figure is drawn the way it was before (its coarse part meshes). Headless runs have nobody to look, so
## they keep the old path unless a test turns this on.
static var enabled := DisplayServer.get_name() != "headless" or OS.get_environment("REALM_FIGURES") == "1"

static var without: Array[StringName] = []      # shapes of hand left out, to measure what they cost (seat_shots.gd)

var sculpt := FigureSculpt.new()
var ok := false
var base := {}                     # group key -> ArrayMesh
var full := {}
var build_us := 0
var face: FaceMesh                 # the moving part of the near mesh's face, once that is made


static func usable() -> bool:
	return enabled and FigureSculpt.available()


## The model of a description with its base mesh, or null when the sculptor does not draw this figure.
static func make(rd: Dictionary, with_full := false) -> FigureModel:
	var t0 := Time.get_ticks_usec()
	var m := FigureModel.new()
	if not m.sculpt.plan(rd):
		return null
	m.ok = true
	var all := PackedInt32Array(range(RigParts.BONES.size()))
	m.bake_base([all])
	if with_full:
		m.bake_full([all])
	m.release()
	m.build_us = Time.get_ticks_usec() - t0
	return m


static func key(bones: PackedInt32Array) -> int:
	var k := 0
	for b in bones:
		k |= 1 << b
	return k


func release() -> void:
	sculpt.look_round()              # where gear lies on this body (GearSeat)
	sculpt.sculptor = null           # the grids are big and cheap to make again from the list


func _grids(clean := false) -> RefCounted:
	if not is_instance_valid(sculpt.sculptor) or (clean and sculpt.painted):
		sculpt.sculpt()
	return sculpt.sculptor


## The near face, made on the head as it was carved (before the far one is painted on it).
func _face() -> FaceMesh:
	var f: Dictionary = sculpt.spec.get("face", {})
	if not is_instance_valid(face) and not f.is_empty() and f.has("num") and str(f.get("hat", "")) != "bascinet" and not bool(f.get("sealed", false)):
		face = FaceMesh.build(f, sculpt.ops, _grids(true), float(sculpt.ops.physique.get("head", 1.0)))
	return face


## A group's bones with the cloth and the tools that hang from them.
static func _dressed(bones: PackedInt32Array) -> PackedInt32Array:
	var out := bones.duplicate()
	if bones.has(0):
		out.append(FigureOps.bone_index(&"skirt"))
		out.append(FigureOps.bone_index(&"worn_hammer"))
	if bones.has(1):
		out.append(FigureOps.bone_index(&"worn_tool"))
	return out


func bake_base(groups: Array) -> void:
	var s := _grids()
	sculpt.paint_far()
	sculpt.sway(false)
	for bones: PackedInt32Array in groups:
		var k := key(bones)
		if base.has(k):
			continue
		var none := PackedInt32Array()
		base[k] = _mesh([_handed(s.call(&"bake", _dressed(bones), 2, none, true), bones, true), _handed(s.call(&"bake", _dressed(bones), 4, none, true), bones, true)], [EDGE_UNIT])


func bake_full(groups: Array) -> void:
	face = null                       # made anew: its corners go into the mesh and are not kept
	var s := _grids(true)
	var none := PackedInt32Array()
	sculpt.sway(true)
	var near := {}
	for bones: PackedInt32Array in groups:
		var k := key(bones)
		if full.has(k):
			continue
		near[k] = _handed(s.call(&"bake", _dressed(bones), 1, none, true), bones, false)
		if bones.has(2) and is_instance_valid(_face()):
			near[k] = _append(near[k], face.arrays())
	sculpt.paint_far()
	for bones: PackedInt32Array in groups:
		var k := key(bones)
		if near.has(k):
			full[k] = _mesh([near[k], _handed(s.call(&"bake", _dressed(bones), 2, none, true), bones, true, true), _handed(s.call(&"bake", _dressed(bones), 4, none, true), bones, true, true)], [EDGE_HALF, EDGE_UNIT])
	if is_instance_valid(face):
		face.forget()


## The near mesh's arrays without its LODs (tools that look at it offline).
func near_arrays(bones: PackedInt32Array) -> Array:
	var s := _grids(true)
	sculpt.sway(true)
	var a := _handed(s.call(&"bake", _dressed(bones), 1, PackedInt32Array(), true), bones, false)
	return _append(a, face.arrays()) if bones.has(2) and _face() != null else a


## Two sets of skinned arrays as one.
static func _append(a: Array, b: Array) -> Array:
	if a.is_empty() or b.is_empty():
		return b if a.is_empty() else a
	var first := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var idx: PackedInt32Array = (b[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for i in idx.size():
		idx[i] += first
	a[Mesh.ARRAY_INDEX] = (a[Mesh.ARRAY_INDEX] as PackedInt32Array) + idx
	a[Mesh.ARRAY_VERTEX] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array) + (b[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	a[Mesh.ARRAY_NORMAL] = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array) + (b[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	a[Mesh.ARRAY_COLOR] = (a[Mesh.ARRAY_COLOR] as PackedColorArray) + (b[Mesh.ARRAY_COLOR] as PackedColorArray)
	a[Mesh.ARRAY_TEX_UV] = (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array) + (b[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
	a[Mesh.ARRAY_BONES] = (a[Mesh.ARRAY_BONES] as PackedInt32Array) + (b[Mesh.ARRAY_BONES] as PackedInt32Array)
	a[Mesh.ARRAY_WEIGHTS] = (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array) + (b[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array)
	return a


## Adds the hands (HandMesh) and the gloves' cuffs of a group's bones to its baked arrays. `far` draws the plain ones; the
## far levels of a near mesh have every shape, for there a hand may be showing one the base mesh does not know.
func _handed(a: Array, bones: PackedInt32Array, far: bool, every := false) -> Array:
	for side: String in ["_r", "_l"]:
		var hand := FigureOps.bone_index(StringName("hand" + side))
		if bones.has(hand):
			for shape: StringName in HandMesh.SHAPES:
				if without.has(shape):
					continue
				if side == "_l" and bool((HandMesh.SHAPES[shape] as Dictionary).get("right_only", false)):
					continue
				if not far or every or str(HandMesh.FAR[shape]) == str(shape):
					a = _join(a, hand_arrays(shape, side == "_r", far), FigureOps.bone_index(StringName("hand%s_%s" % [side, shape])), Vector3.ZERO)
		var fore := FigureOps.bone_index(StringName("lower_arm" + side))
		if bones.has(fore):
			a = _join(a, hand_arrays(&"cuff", side == "_r", far), fore, (sculpt.joints[hand] - sculpt.joints[fore]) / 16.0)
	return a


## One hand of this person in a shape, or the cuff of his glove (&"cuff": none for bare hands); empty where a hand is lost.
func hand_arrays(shape: StringName, right: bool, far := false) -> Array:
	var wear := HandMesh.wear_of(sculpt)
	var wounds: Dictionary = sculpt.spec.wounds
	if (right and wounds.get("lost_hand", false)) or (str(shape) == "cuff" and str(wear.kind) == "skin"):
		return []
	var lost := 2 if right and wounds.get("lost_fingers", false) else 0
	return HandMesh.build(shape, right, HandMesh.size_of(sculpt), wear.kind, far, lost).arrays(wear)


static func _join(a: Array, b: Array, bone: int, at: Vector3) -> Array:
	if b.is_empty():
		return a
	var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	var n := v.size()
	if at != Vector3.ZERO:
		v = Transform3D(Basis.IDENTITY, at) * v
	var on := PackedInt32Array()
	on.resize(n * 4)
	on.fill(bone)
	var w := PackedFloat32Array()
	w.resize(n * 4)
	for i in n:
		w[i * 4] = 1.0
	var first := 0
	if a.is_empty():
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = b[Mesh.ARRAY_INDEX]
		for c: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
			a[c] = b[c]
		a[Mesh.ARRAY_BONES] = on
		a[Mesh.ARRAY_WEIGHTS] = w
		return a
	first = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var idx: PackedInt32Array = (b[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for i in idx.size():
		idx[i] += first
	a[Mesh.ARRAY_VERTEX] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array) + v
	a[Mesh.ARRAY_INDEX] = (a[Mesh.ARRAY_INDEX] as PackedInt32Array) + idx
	for c: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		a[c] = _joined(a[c], b[c])
	a[Mesh.ARRAY_BONES] = (a[Mesh.ARRAY_BONES] as PackedInt32Array) + on
	a[Mesh.ARRAY_WEIGHTS] = (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array) + w
	return a


## Two buffers of one kind end to end, each kind by its own type (tools/op_lint: this runs on workers).
static func _joined(x: Variant, y: Variant) -> Variant:
	if x is PackedVector3Array:
		return (x as PackedVector3Array) + (y as PackedVector3Array)
	if x is PackedVector2Array:
		return (x as PackedVector2Array) + (y as PackedVector2Array)
	if x is PackedColorArray:
		return (x as PackedColorArray) + (y as PackedColorArray)
	if x is PackedInt32Array:
		return (x as PackedInt32Array) + (y as PackedInt32Array)
	return (x as PackedFloat32Array) + (y as PackedFloat32Array)


## One surface: the first arrays are drawn near, the rest are its LODs (their vertices follow in the same buffers).
static func _mesh(levels: Array, edges: Array) -> ArrayMesh:
	var a: Array = levels[0]
	if a.is_empty():
		return null
	var lods := {}
	for i in range(1, levels.size()):
		var l: Array = levels[i]
		if l.is_empty():
			continue
		var at := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var idx: PackedInt32Array = l[Mesh.ARRAY_INDEX]
		for n in idx.size():
			idx[n] += at
		lods[edges[i - 1]] = idx
		for c: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			a[c] = _joined(a[c], l[c])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	m.surface_set_name(0, "voxel")
	m.surface_set_material(0, RigBake.material())
	return m


## Unskinned mesh of one bone in the bone's own space: the first-person sleeves.
func bone_mesh(bone: StringName) -> ArrayMesh:
	return _plain(bone_arrays(bone))


## The same as arrays: a worker must not read a mesh back from the renderer (it would wait for the main thread).
func bone_arrays(bone: StringName) -> Array:
	var a: Array = _grids(true).call(&"bake", PackedInt32Array([FigureOps.bone_index(bone)]), 1, FigureSculpt.folded(), false)
	if bone == &"head" and is_instance_valid(_face()):
		a.resize(Mesh.ARRAY_MAX)
		for c: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			a[c] = PackedInt32Array() if c == Mesh.ARRAY_BONES else PackedFloat32Array()
		a = _append(a, face.arrays())
		a[Mesh.ARRAY_BONES] = null
		a[Mesh.ARRAY_WEIGHTS] = null
	return a


## Unskinned mesh of one hand in a shape, or of the cuff (about the wrist joint).
func hand_mesh(shape: StringName, right: bool) -> ArrayMesh:
	return _plain(hand_arrays(shape, right))


static func _plain(arr: Array) -> ArrayMesh:
	if arr.is_empty():
		return null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_name(0, "voxel")
	m.surface_set_material(0, RigBake.material())
	return m


# ---------- work in the background ----------

## One piece of work for a rig: make the model, or make its full meshes. Holds no node.
class Job extends RefCounted:
	var rd: Dictionary
	var model: FigureModel
	var groups: Array
	var want_full := false
	var task := -1

	func run() -> void:
		if not is_instance_valid(model):
			model = FigureModel.new()
			if not model.sculpt.plan(rd):
				return
			model.ok = true
		if not model.ok:
			return
		model.bake_base(groups)
		if want_full:
			model.bake_full(groups)
		model.release()


## The hands and sleeves of one person for the first-person view, every shape of hand, made in the background; `ready` comes on the main
## thread when `meshes` {bone: ArrayMesh} can be used.
class ArmJob extends Job:
	signal ready
	const BONES: Array[StringName] = [&"lower_arm_r", &"lower_arm_l"]      # the sleeves: HandMesh's long one, in what each forearm wears
	var meshes := {}

	func run() -> void:
		model = FigureModel.new()
		if model.sculpt.plan(rd):
			model.ok = true
			for b: StringName in BONES:
				var m := model.bone_arrays(b)
				if not m.is_empty():
					var wear := HandMesh.sleeve_of(m)
					var kind: StringName = wear["kind"]
					var hand: StringName = HandMesh.wear_of(model.sculpt)["kind"]
					if kind == &"cloth" and hand != &"skin":
						kind = &"tucked"
						wear["kind"] = kind
					meshes[b] = FigureModel._plain(HandMesh.build(&"sleeve", b == &"lower_arm_r", HandMesh.size_of(model.sculpt), kind).arrays(wear))
			for side: String in ["_r", "_l"]:
				for shape: StringName in HandMesh.SHAPES.keys() + HandMesh.VIEW_SHAPES:
					var m := model.hand_mesh(shape, side == "_r")
					if is_instance_valid(m):
						meshes[StringName("hand%s_%s" % [side, shape])] = m
			model.release()
		emit_signal.call_deferred(&"ready")


const AT_ONCE := 4                 # background jobs in flight for the whole game
static var _running: Array[Job] = []
static var _left: Array[Job] = []  # whose rig went away first


## Starts a job when there is room; false = ask again next frame.
static func start(j: Job) -> bool:
	_reap()
	if _running.size() >= AT_ONCE:
		return false
	settle_at_the_end(settle)
	RigBake.material()             # made once, on the main thread
	FigureOps.bone_index(&"hips")
	j.task = WorkerThreadPool.add_task(j.run, false, "FigureModel")
	_running.append(j)
	return true


static func finished(j: Job) -> bool:
	if j.task < 0 or not WorkerThreadPool.is_task_completed(j.task):
		return false
	WorkerThreadPool.wait_for_task_completion(j.task)
	j.task = -1
	_running.erase(j)
	return true


## The rig is going: let the job end by itself.
static func abandon(j: Job) -> void:
	if j.task >= 0:
		_left.append(j)


static var _eyes: Array[Vector3] = []
static var _looks: Array[Vector3] = []      # which way each of them looks
static var _eyes_frame := -1


## Where every camera that draws the main world stands, gathered once a frame: the window's, and one per split view.
static func eyes(tree: SceneTree) -> Array[Vector3]:
	var fr := Engine.get_process_frames()
	if fr == _eyes_frame:
		return _eyes
	_eyes_frame = fr
	_eyes.clear()
	_looks.clear()
	var c := tree.root.get_camera_3d()
	if c != null:
		_eyes.append(c.global_position)
		_looks.append(-c.global_basis.z)
	for n: Node in tree.get_nodes_in_group(&"figure_eyes"):
		if n is Camera3D and n.is_inside_tree():
			_eyes.append((n as Camera3D).global_position)
			_looks.append(-(n as Camera3D).global_basis.z)
	return _eyes


## Whether nobody can see a person who stands at `at`: behind every camera, or far out to the side of what it takes in.
static func out_of_sight(tree: SceneTree, at: Vector3) -> bool:
	eyes(tree)
	for i in _eyes.size():
		var to := at - _eyes[i]
		var d := to.length()
		if d < 3.0 or to.dot(_looks[i]) > d * 0.3:
			return false
	return not _eyes.is_empty()


const SHADOW_NEAR_M := 14.0         # a lamp behind somebody nearer than this may throw his shadow before an eye
const SHADOW_OF_M := 2.2            # the head of whoever casts, with what he wears on it
const SHADOW_SLOPE := 0.25          # ground that falls away so steeply draws a shadow out
const SHADOW_LONG_M := 15.0         # longer than this it may lie anywhere
const SUNS := &"figure_suns"        # every sun that throws shadows (AtmosphereRig, ValleyWorld)
static var planted_no_shadow := false      # tests: whoever is behind the eye rests, wherever his shadow falls
static var _shades: Array[Vector3] = []    # from somebody's feet to the end of his shadow, one for each sun
static var _shades_frame := -1


static func _shades_now(tree: SceneTree) -> Array[Vector3]:
	var fr := Engine.get_process_frames()
	if fr == _shades_frame:
		return _shades
	_shades_frame = fr
	_shades.clear()
	for n: Node in tree.get_nodes_in_group(SUNS):
		var l := n as DirectionalLight3D
		if l == null or not l.is_visible_in_tree() or not l.shadow_enabled:
			continue
		var d := -l.global_basis.z
		var flat := Vector2(d.x, d.z).length()
		var k := -d.y / maxf(flat, 0.0001) - SHADOW_SLOPE
		var m := SHADOW_OF_M / k if k > 0.0 else INF
		_shades.append(Vector3(d.x, 0.0, d.z) / maxf(flat, 0.0001) * m if m <= SHADOW_LONG_M else Vector3.INF)
	return _shades


## Whether neither he who stands at `at` nor, when he `casts`, his shadow can be in any picture. In doubt it says no.
static func unseen(tree: SceneTree, at: Vector3, casts: bool) -> bool:
	if not out_of_sight(tree, at):
		return false
	if not casts or planted_no_shadow:
		return true
	var shades := _shades_now(tree)
	if shades.is_empty():
		return false
	for i in _eyes.size():
		var to := at - _eyes[i]
		if to.length() < SHADOW_NEAR_M:
			return false
		for s: Vector3 in shades:
			if not s.is_finite() or _reaches(to, s, _looks[i]):
				return false
	return true


## Whether any of the way from `to` along `s` is before an eye that looks along `look` (out_of_sight's cone and its 3 m).
## How far inside the cone a point lies is concave along a straight way: outside at both ends and falling off from one of them, all is outside.
static func _reaches(to: Vector3, s: Vector3, look: Vector3) -> bool:
	var end := to + s
	var d0 := to.length()
	var d1 := end.length()
	if d1 < 3.0 or end.dot(look) > d1 * 0.3 or Geometry3D.get_closest_point_to_segment(Vector3.ZERO, to, end).length() < 3.0:
		return true
	return s.dot(look) > 0.3 * to.dot(s) / d0 and s.dot(look) < 0.3 * end.dot(s) / d1


static func _reap() -> void:
	for i in range(_left.size() - 1, -1, -1):
		if _left[i].task < 0 or finished(_left[i]):
			_left.remove_at(i)


## The game ends: whoever still has workers waits for them there (`wait`), once, and nowhere in play. A task nobody waited for
## runs on while the scripts go. The workers ask the renderer nothing (test_worker_readback), so this wait has an end.
static func settle_at_the_end(wait: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not tree.root.tree_exiting.is_connected(wait):
		tree.root.tree_exiting.connect(wait)


## Waits for everything in flight (the end of the game, tests).
static func settle() -> void:
	for j: Job in _running.duplicate():
		if j.task >= 0:
			WorkerThreadPool.wait_for_task_completion(j.task)
			j.task = -1
	_running.clear()
	_left.clear()
