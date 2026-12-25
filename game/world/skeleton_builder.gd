class_name SkeletonBuilder
extends CharacterKit
## The crypt's dead, as bones rather than lumps: a skull with deep sockets, a nasal hole and a row of
## teeth; a spine, ribs as separate arcs with daylight between them, a pelvis bowl, long bones with
## knobbed joints. Poses: &"slumped" (sat against something, legs out, arms dropped) and &"hung"
## (chained up by the wrists, knees buckled). The head is its own part: VoxelNpc's &"bones" action
## lets it snap round to follow you, twitch, and settle back. Faces +z.

const BODY_SIZE := Vector3i(24, 30, 26)
const HEAD_SIZE := Vector3i(16, 14, 16)
const PIVOT := Vector3(8.0, 1.0, 7.0)

var pose := &"slumped"
var body: VoxelVolume
var head: VoxelVolume
var _neck := Vector3(12, 16, 8)


## `pose_or_look`: &"slumped" / &"hung" (as the chapel places them) or an NpcLook.
func _init(pose_or_look: Variant) -> void:
	var l: NpcLook = pose_or_look if pose_or_look is NpcLook else NpcLook.from_reference_skeleton(pose_or_look)
	super(VoxelPalette.new(l.kit if l.kit != &"" else &"people"), l)
	pose = look.recipe.get("pose", &"slumped")


func build() -> void:
	body = new_volume(BODY_SIZE)
	head = new_volume(HEAD_SIZE)
	if pose == &"hung":
		_hung()
	else:
		_slumped()
	_skull()


func parts() -> Dictionary:
	return {body = body, body_size = BODY_SIZE, neck = _neck, head = head, head_size = HEAD_SIZE, pivot = PIVOT,
			action = &"bones", head_rest = Vector3(0.45, 0.35, 0.25) if pose == &"slumped" else Vector3(0.7, -0.2, -0.15)}


func _bone(a: Vector3, b: Vector3, r: float = 0.8) -> void:
	_limb(body, a, b, r, r, &"bone")
	_ell(body, a, Vector3(1.1, 1.1, 1.1), &"bone")          # knobbed joint ends
	_ell(body, b, Vector3(1.1, 1.1, 1.1), &"bone")


## Spine from the pelvis up to the neck, ribs hung off it, collarbones and shoulder blades.
func _trunk(pelvis: Vector3, neck: Vector3) -> void:
	var up := (neck - pelvis).normalized()
	var fwd := Vector3(0, 0, 1)
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var side := up.cross(fwd).normalized()
	for i in 13:
		var p := pelvis.lerp(neck, i / 12.0)
		_px(body, int(p.x), int(p.y), int(p.z), &"bone", 1 + i % 2)
		_px(body, int(p.x), int(p.y), int(p.z - 1), &"bone", 2)
	# Ribs: five arcs each side from the spine round to the breastbone, a gap between each.
	for k in 5:
		var t := 0.45 + k * 0.1
		var c := pelvis.lerp(neck, t)
		var rw := 4.6 - absf(k - 2) * 0.35
		for a in range(0, 15):
			var ang := a / 14.0 * PI
			for s: int in [-1, 1]:
				var q := c + side * s * sin(ang) * rw + fwd * (1.2 - cos(ang) * 3.4) * -1.0 + fwd * 1.2 - up * sin(ang) * 0.8
				_px(body, int(q.x), int(q.y), int(q.z), &"bone", 1 if sin(ang) > 0.5 else 2)
	_bone(pelvis.lerp(neck, 0.48) + fwd * 4.4, pelvis.lerp(neck, 0.86) + fwd * 4.2, 0.6)   # breastbone
	for s: int in [-1, 1]:
		_bone(neck - up * 1.0 + fwd * 1.5, neck - up * 1.6 + side * s * 5.2 + fwd * 0.5, 0.6)  # collarbones
	# Pelvis: a bowl, open at the front.
	for a in range(0, 20):
		var ang := a / 19.0 * TAU
		var q := pelvis + side * cos(ang) * 3.4 + fwd * sin(ang) * 2.4
		if sin(ang) > 0.6:
			continue
		_px(body, int(q.x), int(q.y), int(q.z), &"bone", 1)
		_px(body, int(q.x), int(q.y + 1), int(q.z), &"bone", 2)


## Sat on the floor against a wall or a coffin, legs out in front, arms dropped, head lolled.
func _slumped() -> void:
	var pelvis := Vector3(12, 3.0, 6.0)
	_neck = Vector3(12, 16.5, 4.5)
	_trunk(pelvis, _neck)
	for s: int in [-1, 1]:
		var hip := pelvis + Vector3(s * 2.8, 0, 1.0)
		var knee := Vector3(12 + s * 3.6, 4.5, 13.5)
		var foot := Vector3(12 + s * (4.2 + s * 0.6), 1.0, 21.0)
		_bone(hip, knee)
		_bone(knee, foot, 0.7)
		_bone(knee + Vector3(s * 0.8, -0.4, 0.3), foot + Vector3(s * 0.8, 0, -0.6), 0.5)   # the fibula alongside
		_ell(body, foot + Vector3(0, -0.2, 1.6), Vector3(1.1, 0.7, 2.2), &"bone")          # foot bones
		var sh := _neck + Vector3(s * 5.2, -1.8, 0.5)
		var el := Vector3(12 + s * 6.4, 8.0, 6.5)
		var wr := Vector3(12 + s * 7.4, 1.4, 9.0)
		_bone(sh, el, 0.75)
		_bone(el, wr, 0.6)
		for f in 4:
			_px(body, int(wr.x + s * (f % 2)), 0, int(wr.z + 1 + f / 2), &"bone", 2)        # finger bones on the floor


## Hung by the wrists from a ring above, knees buckled, toes trailing.
func _hung() -> void:
	var pelvis := Vector3(12, 9.0, 8.0)
	_neck = Vector3(12, 21.0, 8.0)
	_trunk(pelvis, _neck)
	for s: int in [-1, 1]:
		var hip := pelvis + Vector3(s * 2.8, 0, 1.0)
		var knee := Vector3(12 + s * 3.0, 4.5, 12.0)
		var foot := Vector3(12 + s * 3.2, 0.5, 8.5)
		_bone(hip, knee)
		_bone(knee, foot, 0.7)
		var sh := _neck + Vector3(s * 5.2, -1.8, 0.5)
		var el := Vector3(12 + s * 7.0, 25.0, 8.0)
		var wr := Vector3(12 + s * 3.0, 28.5, 7.5)
		_bone(sh, el, 0.75)
		_bone(el, wr, 0.6)
		_px(body, int(wr.x), 29, int(wr.z), &"dplank", 0)    # the rope round the wrists
	for y in range(28, 30):
		for x in range(14 - 4, 14 + 2):
			_px(body, x, y, 7, &"leather", 2)


## The skull: a domed cranium, deep sockets, a nasal hole, cheekbones, a jaw a little open on
## its teeth.
func _skull() -> void:
	var v := head
	_ell(v, Vector3(8, 7.6, 7.0), Vector3(4.3, 4.4, 4.8), &"bone")
	_ell(v, Vector3(8, 4.0, 9.6), Vector3(3.2, 2.0, 2.6), &"bone")
	for s: int in [-1, 1]:
		for y in range(5, 8):
			for x in range(0, 2):
				var ex := 8 + s * (1 + x) - (1 if s < 0 else 0)
				for z in range(9, 13):
					if v.get_voxel(ex, y, z) != 0 and z >= 10:
						_px(v, ex, y, z, &"black", 2 if z > 10 else 1)      # deep sockets
		_px(v, 8 + s * 4 - (1 if s < 0 else 0), 4, 9, &"bone", 0)          # cheekbones
	_px(v, 7, 4, 12, &"black", 2)                                         # nasal hole
	_px(v, 8, 4, 12, &"black", 2)
	_px(v, 7, 5, 12, &"black", 1)
	for x in range(6, 10):
		_px(v, x, 2, 11, &"bone", 0)                                       # upper teeth
	_px(v, 7, 2, 12, &"black", 0)
	# The jaw: hanging a voxel open.
	for x in range(5, 11):
		for z in range(7, 12):
			if Vector2(x + 0.5 - 8.0, (z + 0.5 - 8.5) * 0.8).length() < 3.2 and z > 8 - absi(x - 8) / 2:
				_px(v, x, 0, z, &"bone", 2)
	for x in range(6, 10):
		_px(v, x, 1, 11, &"bone", 1)                                       # lower teeth
	# Age: stains and cracks.
	for y in HEAD_SIZE.y:
		for z in HEAD_SIZE.z:
			for x in HEAD_SIZE.x:
				if _is(v, x, y, z, &"bone") and VoxelVolume.hash3(x, y, z) < 0.12:
					_px(v, x, y, z, &"bone", 2)
	for k in 4:
		_px(v, 9 + k / 2, 11 - k, 6 + k, &"black", 0)                     # a crack over the brow
