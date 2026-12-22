class_name TickSmooth
extends RefCounted
## Bodies that move on the physics tick (the hero, a horse, the inn's people) drawn between two ticks (lane
## prod-motion). At any frame rate that is not the tick rate they were drawn standing for a frame or two and then
## stepping on. The engine's own interpolation does it, but only for the nodes that ask here: everything else in the
## game is moved every frame by itself, and interpolating that as well would drag it a tick behind.
##
## A posed skeleton is not a node, so VoxelRig and CreatureRig blend their last two poses by fraction().


## Off until it is proven beside the world: with the tree's interpolation on, a MultiMesh filled before it is in the tree
## (the flora) was drawn with every instance at its node's origin, the whole wood on the village square (12-22).
const ON := false


## Draws `body` (moved in _physics_process) between its ticks. Call it once it is in the tree.
static func ask(body: Node3D) -> void:
	if not ON:
		return
	var tree := body.get_tree()
	if tree == null:
		return
	if not tree.physics_interpolation:
		tree.root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # nobody who did not ask
		tree.physics_interpolation = true
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	body.reset_physics_interpolation()


## How far between the last pose and this one the frame being drawn is: 1 for a rig that is not drawn between ticks, or
## that was not posed in the last tick (`posed` = Engine.get_physics_frames() then).
static func fraction(node: Node3D, posed: int) -> float:
	if posed != Engine.get_physics_frames() or Engine.is_in_physics_frame() or not node.is_physics_interpolated_and_enabled():
		return 1.0
	return clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
