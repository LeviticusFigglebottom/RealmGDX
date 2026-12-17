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

## Off: every figure is drawn the way it was before (its coarse part meshes). Headless runs have nobody to look, so
## they keep the old path unless a test turns this on.
static var enabled := DisplayServer.get_name() != "headless" or OS.get_environment("REALM_FIGURES") == "1"

var sculpt := FigureSculpt.new()
var ok := false
var base := {}                     # group key -> ArrayMesh
var full := {}
var build_us := 0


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
	sculpt.sculptor = null           # the grids are big and cheap to make again from the list


func _grids() -> RefCounted:
	if sculpt.sculptor == null:
		sculpt.sculpt()
	return sculpt.sculptor


## A group's own bones plus the interchangeable ones that ride them (`faces` false: hands only).
static func _with_extras(bones: PackedInt32Array, faces: bool) -> PackedInt32Array:
	var out := bones.duplicate()
	for e: StringName in FigureOps.EXTRA:
		var p := FigureSculpt.parent_of(e)
		if (faces or p != &"head") and bones.has(FigureOps.bone_index(p)):
			out.append(FigureOps.bone_index(e))
	return out


static func _rest_face() -> PackedInt32Array:
	return FigureSculpt.folded().slice(0, 6)


func bake_base(groups: Array) -> void:
	var s := _grids()
	for bones: PackedInt32Array in groups:
		var k := key(bones)
		if base.has(k):
			continue
		var set_b := _with_extras(bones, false)
		base[k] = _mesh([s.call(&"bake", set_b, 2, _rest_face(), true), s.call(&"bake", set_b, 4, _rest_face(), true)], [EDGE_UNIT])


func bake_full(groups: Array) -> void:
	var s := _grids()
	for bones: PackedInt32Array in groups:
		var k := key(bones)
		if full.has(k):
			continue
		var set_b := _with_extras(bones, false)
		full[k] = _mesh([s.call(&"bake", _with_extras(bones, true), 1, PackedInt32Array(), true),
			s.call(&"bake", set_b, 2, _rest_face(), true), s.call(&"bake", set_b, 4, _rest_face(), true)], [EDGE_HALF, EDGE_UNIT])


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
			a[c] = a[c] + l[c]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	m.surface_set_name(0, "voxel")
	m.surface_set_material(0, RigBake.material())
	return m


## Unskinned mesh of one bone with its hand closed or open, in the bone's own space: the first-person arms.
func bone_mesh(bone: StringName, grip := true) -> ArrayMesh:
	var arr: Array = _grids().call(&"bake", PackedInt32Array([FigureOps.bone_index(bone)]), 1, FigureSculpt.folded(grip, grip), false)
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
		if model == null:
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


## The hands and sleeves of one person for the first-person view, sculpted in the background; `ready` comes on the main
## thread when `meshes` {bone: ArrayMesh} can be used.
class ArmJob extends Job:
	signal ready
	const BONES: Array[StringName] = [&"hand_r", &"lower_arm_r", &"upper_arm_r", &"hand_l", &"lower_arm_l", &"upper_arm_l"]
	var meshes := {}

	func run() -> void:
		model = FigureModel.new()
		if model.sculpt.plan(rd):
			model.ok = true
			for b: StringName in BONES:
				var m := model.bone_mesh(b, true)
				if m != null:
					meshes[b] = m
			var open := model.bone_mesh(&"hand_l", false)
			if open != null:
				meshes[&"hand_l_open"] = open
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
static var _eyes_frame := -1


## Where every camera that draws the main world stands, gathered once a frame: the window's, and one per split view.
static func eyes(tree: SceneTree) -> Array[Vector3]:
	var fr := Engine.get_process_frames()
	if fr == _eyes_frame:
		return _eyes
	_eyes_frame = fr
	_eyes.clear()
	var c := tree.root.get_camera_3d()
	if c != null:
		_eyes.append(c.global_position)
	for n: Node in tree.get_nodes_in_group(&"figure_eyes"):
		if n is Camera3D and n.is_inside_tree():
			_eyes.append((n as Camera3D).global_position)
	return _eyes


static func _reap() -> void:
	for i in range(_left.size() - 1, -1, -1):
		if _left[i].task < 0 or finished(_left[i]):
			_left.remove_at(i)


## Waits for everything in flight (scene teardown, tests).
static func settle() -> void:
	for j: Job in _running.duplicate():
		if j.task >= 0:
			WorkerThreadPool.wait_for_task_completion(j.task)
			j.task = -1
	_running.clear()
	_left.clear()
