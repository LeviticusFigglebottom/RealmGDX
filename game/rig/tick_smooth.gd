class_name TickSmooth
extends Node
## Bodies that move on the physics tick (the hero, a horse, the inn's people) drawn between two ticks (lane
## prod-motion). At any frame rate that is not the tick rate they were drawn standing for a frame or two and then
## stepping on.
##
## It does NOT use the engine's own interpolation, and nothing in the game may: SceneTree.physics_interpolation is one
## switch for the whole tree, and what was put up but not drawn yet when it is thrown is lost in the picture for good: the
## places of a MultiMesh filled one instance at a time, and lamps. The flora is filled behind the loading card, the hero came
## in behind the same card: the whole wood stood on the village square, and the barrow had no torches (12-22,
## tests/motion/test_tree_switch.gd shows both). It had no walls either: that a plain mesh is lost is not shown.
##
## Only the picture is moved, never a node: just before each draw the visual instances of a body are put, in the rendering
## server, where the body was between its last two ticks. Hit boxes, sockets and saves know nothing of it.
##   ask(body)   once, in the tree. A body has a `rig` (VoxelRig or CreatureRig) or none.
##   at(body)    where the body is drawn this frame: what a camera that follows it must use.

const FAR_M := 1.5                 # further than this in one tick is a jump (set down elsewhere): never drawn on the way
const LIST_EVERY := 20             # frames between two looks at which things a body carries

## Nothing is drawn headless, so nothing is smoothed there; the motion probe's own runs switch it on.
static var on := DisplayServer.get_name() != "headless"
static var _me: TickSmooth = null


class Body extends RefCounted:
	var node: Node3D
	var was := Transform3D.IDENTITY       # after the last tick but one, and after the last
	var now := Transform3D.IDENTITY
	var tick := -1
	var frame := -1
	var drawn := Transform3D.IDENTITY
	var list: Array = []                  # [VisualInstance3D, bone index or -1]
	var listed := -1000


var _bodies := {}                         # instance id -> Body


static func ask(body: Node3D) -> void:
	if not on or not body.is_inside_tree():
		return
	if _me == null or not is_instance_valid(_me):
		_me = TickSmooth.new()
		_me.name = "TickSmooth"
		body.get_tree().root.add_child.call_deferred(_me)
	var b := Body.new()
	b.node = body
	_me._bodies[body.get_instance_id()] = b


static func at(body: Node3D) -> Transform3D:
	var b: Body = _me._bodies.get(body.get_instance_id()) if _me != null and is_instance_valid(_me) else null
	if b == null or Engine.is_in_physics_frame():
		return body.global_transform
	return _step(b)


## A body set down somewhere on purpose: nothing to be drawn between.
static func reset(body: Node3D) -> void:
	var b: Body = _me._bodies.get(body.get_instance_id()) if _me != null and is_instance_valid(_me) else null
	if b != null:
		b.tick = -1
		b.frame = -1


## Something it carries hangs on another bone now (a sword from the hand to the hip): until the next look at what it carries
## that would be drawn as if the hand still had it, beside its scabbard.
static func carries_anew(body: Node) -> void:
	var b: Body = _me._bodies.get(body.get_instance_id()) if body != null and _me != null and is_instance_valid(_me) else null
	if b != null:
		b.listed = -1000


## How far between a rig's last pose and this one the frame being drawn is: 1 for a rig whose body is not smoothed, or
## that was not posed in the last tick (`posed` = Engine.get_physics_frames() then).
static func fraction(rig: Node3D, posed: int) -> float:
	if not smooths(rig.get_parent()) or posed != Engine.get_physics_frames() or Engine.is_in_physics_frame():
		return 1.0
	return clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)


static func smooths(body: Node) -> bool:
	return body != null and _me != null and is_instance_valid(_me) and _me._bodies.has(body.get_instance_id())


static func _step(b: Body) -> Transform3D:
	var frame := Engine.get_process_frames()
	if b.frame == frame:
		return b.drawn
	b.frame = frame
	var raw := b.node.global_transform
	var tick := Engine.get_physics_frames()
	if b.tick < 0:
		b.was = raw
		b.now = raw
	elif tick != b.tick:
		var n := tick - b.tick
		b.was = b.now if n == 1 else b.now.interpolate_with(raw, float(n - 1) / float(n))
		b.now = raw
	elif raw != b.now:                       # moved without a tick: set down there
		b.was = raw
		b.now = raw
	b.tick = tick
	if b.was.origin.distance_to(b.now.origin) > FAR_M:
		b.was = b.now
	b.drawn = b.now if b.was == b.now else b.was.interpolate_with(b.now, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
	return b.drawn


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_draw_bodies)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_draw_bodies)


## After every _process and after the tree has told the server where its nodes are: the last word on what is drawn.
func _draw_bodies() -> void:
	for id: int in _bodies.keys():
		var b: Body = _bodies[id]
		if not is_instance_valid(b.node):
			_bodies.erase(id)
			continue
		if not b.node.is_inside_tree() or not b.node.is_visible_in_tree():
			b.tick = -1
			continue
		_put(b)


func _put(b: Body) -> void:
	var drawn := _step(b)
	var raw := b.node.global_transform
	var frame := Engine.get_process_frames()
	var rig: Node3D = b.node.get(&"rig") as Node3D
	if frame - b.listed >= LIST_EVERY:
		b.listed = frame
		b.list.clear()
		_list(b.node, rig as VoxelRig, -1, b.list)
	var move := drawn * raw.affine_inverse()
	var vr := rig as VoxelRig
	for e: Array in b.list:
		if not is_instance_valid(e[0]):
			continue
		var vi := e[0] as VisualInstance3D
		if not vi.is_inside_tree():
			continue
		var x := vi.global_transform
		if int(e[1]) >= 0 and vr != null:
			# in a hand: with the hand as the skin draws it, between its last two poses
			var bone := vr._bone_list[int(e[1])]
			x = vr.global_transform * vr.drawn_bone(int(e[1])) * bone.global_transform.affine_inverse() * x
		RenderingServer.instance_set_transform(vi.get_instance(), move * x)


## Every drawn thing under `n` with the bone it hangs on (-1: on the body itself). What is top-level keeps its own place.
func _list(n: Node, vr: VoxelRig, bone: int, out: Array) -> void:
	for c: Node in n.get_children(true):
		var n3 := c as Node3D
		if n3 == null or n3.top_level:
			continue
		var on_bone := bone
		if vr != null:
			var i := vr._bone_list.find(n3)
			if i >= 0:
				on_bone = i
		if n3 is VisualInstance3D:
			out.append([n3, on_bone])
		_list(n3, vr, on_bone, out)
