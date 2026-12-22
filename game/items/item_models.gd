class_name ItemModels
extends RefCounted
## Items lane: a weapon by its own model name (WeaponMeshFactory.MODEL_OF). VoxelGear builds it; what the newer items
## say of themselves in voxel_gear_volumes.json is added here, so the gear builder itself stays the weapons lane's:
##   butt        a long haft: how far its foot is from the grip, so it can be stood on the ground
##   hang        cord: it hangs plumb from the fist (HangNode)
##   hand_shape  how the fist closes on it, when its family's shape is wrong
##   a bow       its own draw steps, not the recurve's


static func build(model: String, tier: String) -> Node3D:
	var n := VoxelGear.build_weapon(model, tier)
	var it := VoxelGear.item(model)
	var mi := n.get_node_or_null("Mesh") as MeshInstance3D
	if n is VoxelGear.BowRig:
		var bow := n as VoxelGear.BowRig
		for f in bow.frames.size():
			if bow.frames[f].mesh == null:
				bow.frames[f].mesh = VoxelGear._mesh(model, tier, f)
	if bool(it.get("butt", false)) and mi != null and mi.mesh != null:
		n.set_meta(&"butt_m", -mi.mesh.get_aabb().position.z)
	if it.has("hand_shape"):
		n.set_meta(&"hand_shape", StringName(String(it["hand_shape"])))
	if bool(it.get("hang", false)) and mi != null:
		var h := HangNode.new()
		h.name = "Hang"
		h.mesh_inst = mi
		n.add_child(h)
	return n


## A crossbow's bolt lying by itself: origin at its tail, pointing along +Z.
static func build_bolt(tier: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Bolt"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = VoxelGear._mesh("bolt", tier)
	root.add_child(mi)
	return root


## A net or a sling is cord: it hangs plumb from the fist however the hand is turned, and trails a little as it moves.
class HangNode extends Node3D:
	const FOLLOW := 9.0             # 1/s: how fast it falls back to plumb
	var mesh_inst: MeshInstance3D
	var _up := Vector3.UP           # world: from what hangs to the fist
	var _was := Vector3.INF

	func _process(dt: float) -> void:
		if mesh_inst == null or not is_visible_in_tree() or dt <= 0.0:
			return
		var here := global_position
		var pull := Vector3.UP
		if _was != Vector3.INF:
			pull = (Vector3.UP + ((here - _was) / dt * 0.12).limit_length(1.2)).normalized()
		_was = here
		_up = _up.lerp(pull, 1.0 - exp(-FOLLOW * dt)).normalized()
		var own := global_transform.basis.orthonormalized()
		var side := own.x - _up * own.x.dot(_up)
		if side.length_squared() < 0.01:
			side = own.z - _up * own.z.dot(_up)
		side = side.normalized()
		mesh_inst.basis = own.inverse() * Basis(side, _up, side.cross(_up)) * VoxelGear.FORM_TO_ITEM
