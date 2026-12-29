class_name CrowdRig
extends VoxelRig
## A town or road person. Round one of the AI track built its own one-mesh skinned figure here because a VoxelRig was
## fifteen meshes; the Gear track has since made VoxelRig itself a single skinned draw (RigBake, rig_voxel.gdshader).
## So this is now a VoxelRig and nothing else: it is in the VoxelRig group and on the rig material, which is what the
## camera's actor fade looks for. What is left here is the small crowd-side API (shadow switch, head point).

var leg_drop_m := 0.5                # how far the hips sink when kneeling on both knees
var body_mesh: MeshInstance3D:       # the drawn skin (tests count its surfaces)
	get:
		return skins[0] if not skins.is_empty() else null
var _casts := true
var bearing: Variant = null          # NpcAssembler.posture_pose of who this is, once asked for


func bearing_of(look: NpcLook) -> Dictionary:
	if bearing == null:
		bearing = NpcAssembler.posture_pose(look)
	return bearing


## Builds from a RigParts description (NpcAssembler.build_rig_desc). `mat` and `glow` are passed to VoxelRig.build.
static func from_desc(desc: Dictionary, mat: Material, glow: Material) -> CrowdRig:
	var out := CrowdRig.new()
	out.build(desc, mat, glow)
	# kneeling: the knees, not the ankles, come to the ground
	out.leg_drop_m = (((desc.joints[&"lower_leg_l"] as Vector3) - (desc.root as Vector3)).y - 1.0) * S / out.leg_k
	return out


## The boxes of the two coarse parts a sculpted person is still measured by, for the worker to find (VoxelRig.build, desc
## "coarse"). Boxes, not meshes: a scaled part mesh is read back from the renderer, which only the main thread answers. A
## worker that asks stands still until the main thread is free, and for ever if that is waiting for the worker (22 December).
static func coarse_of(desc: Dictionary) -> Dictionary:
	return {&"torso": RigPhysique.mesh_box(desc.parts[&"torso"]), &"hips": RigPhysique.mesh_box(desc.parts[&"hips"])}


func _init() -> void:
	may_rest = true


func _throws_shadow() -> bool:
	return _casts


## Whether none of a party can be seen (whoever poses them all at one rate).
static func none_seen(rigs: Array[CrowdRig]) -> bool:
	for r in rigs:
		if not r.nobody_sees():
			return false
	return not rigs.is_empty() and not as_before


func nobody_sees() -> bool:
	return super.nobody_sees() and not (as_before and _casts)


## What he is owed when he is to be posed now, in seconds; 0 when nobody sees him and he was not long ago (ValleyResidents.OVERLOOKED_S).
## The frame he comes into sight he is posed, with all he is owed.
var _owed := 0.0


func pose_due(dt: float) -> float:
	if as_before:
		return dt
	_owed += dt
	if _owed < ValleyResidents.OVERLOOKED_S and nobody_sees():
		return 0.0
	var s := _owed
	_owed = 0.0
	return s


## Comes into the picture and goes out of it (a doorway, the far edge of who is drawn) over COME_S instead of in one
## frame. Call it every frame until it says false: then the figure is gone.
const COME_S := 0.35
const COMING := -7                  # set_fade's asker (players are 0 and up)
var _here := 0.0


func come_or_go(want: bool, dt: float) -> bool:
	if want and _here >= 1.0 and visible:
		return true
	_here = move_toward(_here, 1.0 if want else 0.0, dt / COME_S)
	visible = _here > 0.0
	set_fade(1.0 - _here if visible else 0.0, COMING)
	return visible


func _rebake() -> void:
	super._rebake()
	_apply_casts()


## Each shadow cascade a caster falls in is one more draw call, so only the nearest few people cast.
func set_casts_shadow(on: bool) -> void:
	if on == _casts:
		return
	_casts = on
	_apply_casts()


func _apply_casts() -> void:
	for sk in skins:
		if is_instance_valid(sk):
			sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func head_global() -> Vector3:
	return global_transform * Vector3(0.0, height * 0.92, 0.0)


func mesh_count() -> int:
	return skins.size()
