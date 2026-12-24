class_name InStocks
extends RefCounted
## Who kneels in the town's stocks: neck and wrists in the holes of the board (tools/ai_props/aip_stations.py `stocks`), whatever
## their build. The trunk leans until the neck is at its hole's height, the knees go as far back as that needs, and the arms
## are solved to theirs. Metres in the prop's own frame (it lies along x, they look out over +z); the figure's origin stands
## in the middle of the board, on its stand.
##   pose(p, rig, t)  before set_pose: everything but the arms
##   arms(rig, t)     after it

const STAND := 0.125                                  # the top of the planks
const NECK := Vector3(0.0, 0.875, 0.031)              # the middles of the holes
const WRIST := Vector3(0.469, 0.844, 0.031)
const NECK_UP := 0.05                                 # from the neck's joint to the piece of it that lies in the hole
const LEAN := Vector2(15.0, 88.0)                     # degrees: the least and the most a trunk bends
const NAPE := 54.0                                    # how far the neck itself leans: the face looks down and out
const PAST := 0.05                                    # the wrist's joint, before the board
const HIP_SHARE := 0.7                                # of the lean, by the hips


## Where a figure's origin stands for a prop at `pos`, turned by `yaw`.
static func place(pos: Vector3) -> Vector3:
	return pos + Vector3(0.0, STAND, 0.0)


static func pose(p: Dictionary, rig: CrowdRig, t: float) -> void:
	ResidentPoses.apply(p, &"kneel", 0.0, rig.leg_drop_m)
	for k: StringName in [&"step_w", &"step_r", &"step_l", &"rest_r", &"rest_l", &"shoulder_r", &"shoulder_l", &"gear_ik"]:
		p.erase(k)
	var nape := deg_to_rad(NAPE + 3.0 * sin(t * 0.37))
	var hips: Vector3 = rig.rest[&"hips"]
	var drop := VoxelRig.real_hips(p[&"hips_offset"], rig.leg_k, hips.y).y
	var waist: Vector3 = rig.rest[&"torso"]
	var neck: Vector3 = rig.rest[&"head"]
	var along := Vector3(0.0, NECK_UP, 0.0).rotated(Vector3.RIGHT, nape)
	var want := NECK - Vector3(0.0, STAND, 0.0) - along - Vector3(0.0, hips.y + drop, 0.0)
	var lo := deg_to_rad(LEAN.x)
	var hi := deg_to_rad(LEAN.y)
	for i in 14:                                      # the further they lean, the lower the neck
		var mid := (lo + hi) * 0.5
		if (waist.rotated(Vector3.RIGHT, mid * HIP_SHARE) + neck.rotated(Vector3.RIGHT, mid)).y > want.y:
			lo = mid
		else:
			hi = mid
	var lean := (lo + hi) * 0.5
	var got := waist.rotated(Vector3.RIGHT, lean * HIP_SHARE) + neck.rotated(Vector3.RIGHT, lean)
	p[&"hips_abs"] = Vector3.ONE
	p[&"hips_offset"] = Vector3(0.0, drop, want.z - got.z - hips.z)
	p[&"hips"] = Vector3(lean * HIP_SHARE, 0.0, 0.0)
	p[&"torso"] = Vector3(lean * (1.0 - HIP_SHARE), 0.0, 0.0)
	p[&"head"] = Vector3(nape - lean, deg_to_rad(12.0 * sin(t * 0.23)), 0.0)
	for leg: StringName in [&"upper_leg_r", &"upper_leg_l"]:
		p[leg] = (p[leg] as Vector3) - Vector3(lean * HIP_SHARE, 0.0, 0.0)


static func arms(rig: CrowdRig, t: float) -> void:
	for i in 2:
		var side: StringName = &"_r" if i == 0 else &"_l"
		var out := -1.0 if i == 0 else 1.0
		var hole := Vector3(WRIST.x * out, WRIST.y - STAND, WRIST.z)
		var aim := hole + Vector3(0.0, 0.0, PAST)
		var hand := rig.bones[StringName("hand" + side)] as Node3D
		var elbow := rig.bones[StringName("lower_arm" + side)] as Node3D
		var inv := rig.global_transform.affine_inverse()
		for k in 3:                                   # the forearm comes aslant: moved until its line goes through the middle
			rig.reach(side, rig.global_transform * aim, rig.global_transform * (hole - Vector3(0.0, 0.0, 0.3)), 0.0, 1.4 * VoxelRig.S)
			var e := inv * elbow.global_position
			var w := inv * hand.global_position
			if w.z <= hole.z + 0.01 or e.z >= hole.z - 0.02:
				break
			aim += (hole - e.lerp(w, (hole.z - e.z) / (w.z - e.z))) * Vector3(1.0, 1.0, 0.0)
		# the hands hang from the board, a finger moving now and then
		hand.global_basis = Basis(rig.global_basis.x.normalized(), deg_to_rad(38.0 + 6.0 * sin(t * 0.6 + float(i) * 2.0))) * hand.global_basis
