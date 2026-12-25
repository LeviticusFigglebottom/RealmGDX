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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = bearing_of_q12(look)
	ValleyLife.QE("crowd_rig.bearing_of", _qt)
	return _qr


func bearing_of_q12(look: NpcLook) -> Dictionary:
	if bearing == null:
		bearing = NpcAssembler.posture_pose(look)
	return bearing


## Builds from a RigParts description (NpcAssembler.build_rig_desc). `mat` and `glow` are passed to VoxelRig.build.
static func from_desc(desc: Dictionary, mat: Material, glow: Material) -> CrowdRig:
	var _qt := ValleyLife.QB()
	var _qr: CrowdRig = from_desc_q12(desc, mat, glow)
	ValleyLife.QE("crowd_rig.from_desc", _qt)
	return _qr


static func from_desc_q12(desc: Dictionary, mat: Material, glow: Material) -> CrowdRig:
	var out := CrowdRig.new()
	out.build(desc, mat, glow)
	# kneeling: the knees, not the ankles, come to the ground
	out.leg_drop_m = (((desc.joints[&"lower_leg_l"] as Vector3) - (desc.root as Vector3)).y - 1.0) * S / out.leg_k
	return out


## The boxes of the two coarse parts a sculpted person is still measured by, for the worker to find (VoxelRig.build, desc
## "coarse"). Boxes, not meshes: a scaled part mesh is read back from the renderer, which only the main thread answers. A
## worker that asks stands still until the main thread is free, and for ever if that is waiting for the worker (22 December).
static func coarse_of(desc: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = coarse_of_q12(desc)
	ValleyLife.QE("crowd_rig.coarse_of", _qt)
	return _qr


static func coarse_of_q12(desc: Dictionary) -> Dictionary:
	return {&"torso": RigPhysique.mesh_box(desc.parts[&"torso"]), &"hips": RigPhysique.mesh_box(desc.parts[&"hips"])}


## Behind every camera and without a shadow that might fall before one: not drawn, so not moved either. Whoever poses him
## may take his time (`overlooked`); the frame somebody turns round, he goes on.
func _nobody_sees() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _nobody_sees_q12()
	ValleyLife.QE("crowd_rig._nobody_sees", _qt)
	return _qr


func _nobody_sees_q12() -> bool:
	return not _casts and is_inside_tree() and get_viewport() == get_tree().root and FigureModel.out_of_sight(get_tree(), global_position)


## Comes into the picture and goes out of it (a doorway, the far edge of who is drawn) over COME_S instead of in one
## frame. Call it every frame until it says false: then the figure is gone.
const COME_S := 0.35
const COMING := -7                  # set_fade's asker (players are 0 and up)
var _here := 0.0


func come_or_go(want: bool, dt: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = come_or_go_q12(want, dt)
	ValleyLife.QE("crowd_rig.come_or_go", _qt)
	return _qr


func come_or_go_q12(want: bool, dt: float) -> bool:
	if want and _here >= 1.0 and visible:
		return true
	_here = move_toward(_here, 1.0 if want else 0.0, dt / COME_S)
	visible = _here > 0.0
	set_fade(1.0 - _here if visible else 0.0, COMING)
	return visible


func _rebake() -> void:
	var _qt := ValleyLife.QB()
	_rebake_q12()
	ValleyLife.QE("crowd_rig._rebake", _qt)


func _rebake_q12() -> void:
	super._rebake()
	_apply_casts()


## Each shadow cascade a caster falls in is one more draw call, so only the nearest few people cast.
func set_casts_shadow(on: bool) -> void:
	var _qt := ValleyLife.QB()
	set_casts_shadow_q12(on)
	ValleyLife.QE("crowd_rig.set_casts_shadow", _qt)


func set_casts_shadow_q12(on: bool) -> void:
	if on == _casts:
		return
	_casts = on
	_apply_casts()


func _apply_casts() -> void:
	var _qt := ValleyLife.QB()
	_apply_casts_q12()
	ValleyLife.QE("crowd_rig._apply_casts", _qt)


func _apply_casts_q12() -> void:
	for sk in skins:
		if is_instance_valid(sk):
			sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func head_global() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = head_global_q12()
	ValleyLife.QE("crowd_rig.head_global", _qt)
	return _qr


func head_global_q12() -> Vector3:
	return global_transform * Vector3(0.0, height * 0.92, 0.0)


func mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = mesh_count_q12()
	ValleyLife.QE("crowd_rig.mesh_count", _qt)
	return _qr


func mesh_count_q12() -> int:
	return skins.size()
