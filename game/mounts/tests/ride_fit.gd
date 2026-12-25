extends SceneTree
## combat-anim round two: fits the rider's leg angles for the ride poses to Bramble's real voxels, so the legs
## wrap her barrel (every point of the leg's bone line clear of her) with the feet at the stirrups, the same
## stirrup place for the seated, posting and forward-seat poses (the feet stay in the irons; the knees work).
## Prints the angles to paste into rig_style_defaults.gd (left leg; the right is its mirror).
## Run: godot --headless --path game --script res://mounts/tests/ride_fit.gd

const S := 1.0 / 16.0
## Feet (ankle joints) in her frame, voxels from the saddle marker's centre (+x her left, +y up, +z forward).
const ANKLE := Vector3(6.0, -3.8, 1.2)
const CLEAR := 1.15          # voxels from a leg point to the nearest of her voxel centres

var _solid := {}
var _seat := Vector3.ZERO    # voxels
var _a: RigActor
var _rest_h := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var m := AiVoxelModels.model("horse_stand")
	var o: Array = m.get("origin", [0, 0, 0])
	for v: Array in AiVoxelModels.cells_of("horse_stand"):
		_solid[Vector3i(int(v[0]) - int(o[0]), int(v[1]) - int(o[1]), int(v[2]) - int(o[2]))] = true
	var sd: Array = (m.get("markers", {}) as Dictionary).get("saddle", [0, 28, -1])
	_seat = Vector3(float(sd[0]) + 0.5, float(sd[1]), float(sd[2]) + 0.5)
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	_a = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	_a.standalone = false
	await process_frame
	_rest_h = (_a.rig.rest[&"hips"] as Vector3).y
	print("rest hips %.3f m; leg joints: upper %s lower %s foot %s" % [_rest_h, _a.rig.rest[&"upper_leg_l"], _a.rig.rest[&"lower_leg_l"], _a.rig.rest[&"foot_l"]])
	var style := RigWorld.style(&"default")
	for name: StringName in [&"ride", &"ride_post", &"ride_gallop"]:
		var p: Dictionary = style.pose(name).duplicate()
		var leg := [p.get(&"upper_leg_l", Vector3.ZERO), p.get(&"lower_leg_l", Vector3.ZERO), p.get(&"foot_l", Vector3.ZERO)]
		var best := _cost(p, leg)
		var steps := [8.0, 4.0, 2.0, 1.0, 0.5]
		for step: float in steps:
			var improved := true
			var guard := 0
			while improved and guard < 200:
				improved = false
				guard += 1
				for li in 3:
					for ax in 3:
						if li == 2 and ax != 0:
							continue
						if li == 1 and ax == 1:
							continue
						for sgn: float in [1.0, -1.0]:
							var trial := leg.duplicate()
							var v: Vector3 = trial[li]
							v[ax] += step * sgn
							trial[li] = v
							var c := _cost(p, trial)
							if c < best - 1e-6:
								best = c
								leg = trial
								improved = true
		var det := _detail(p, leg)
		print("%s: upper_leg_l = _v(%.0f, %.0f, %.0f), lower_leg_l = _v(%.0f, %.0f, %.0f), foot_l = _v(%.0f, %.0f, %.0f)   cost %.3f  %s" % [
			name, leg[0].x, leg[0].y, leg[0].z, leg[1].x, leg[1].y, leg[1].z, leg[2].x, leg[2].y, leg[2].z, best, det])
	quit()


func _place(p: Dictionary, leg: Array) -> void:
	var q := p.duplicate()
	q[&"upper_leg_l"] = leg[0]
	q[&"lower_leg_l"] = leg[1]
	q[&"foot_l"] = leg[2]
	q[&"upper_leg_r"] = Vector3(leg[0].x, -leg[0].y, -leg[0].z)
	q[&"lower_leg_r"] = Vector3(leg[1].x, -leg[1].y, -leg[1].z)
	q[&"foot_r"] = Vector3(leg[2].x, -leg[2].y, -leg[2].z)
	var rad := {}
	for b in q:
		var v: Vector3 = q[b]
		if b == &"hips_offset":
			rad[b] = v * S
		elif b in [&"shoulder_r", &"shoulder_l", &"gear_ik"]:
			continue
		else:
			rad[b] = Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
	_a.global_transform = Transform3D(Basis.IDENTITY, _seat * S - Vector3(0.0, _rest_h, 0.0))
	_a.rig.set_pose(rad)


## Leg points (voxels, her frame): the bone line hip -> knee -> ankle -> toe.
func _points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var hip := (_a.rig.bones[&"upper_leg_l"] as Node3D).global_position / S
	var knee := (_a.rig.bones[&"lower_leg_l"] as Node3D).global_position / S
	var fn := _a.rig.bones[&"foot_l"] as Node3D
	var ankle := fn.global_position / S
	var toe := fn.global_transform * (Vector3(0.0, -1.5, 1.5) * S) / S
	for seg: Array in [[hip, knee], [knee, ankle], [ankle, toe]]:
		for i in 6:
			out.append((seg[0] as Vector3).lerp(seg[1], (float(i) + 0.5) / 6.0))
	return out


func _clearance(p: Vector3) -> float:
	var best := 9.0
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				var k := c + Vector3i(dx, dy, dz)
				if _solid.has(k):
					best = minf(best, p.distance_to(Vector3(k) + Vector3(0.5, 0.5, 0.5)))
	return best


func _cost(p: Dictionary, leg: Array) -> float:
	_place(p, leg)
	var c := 0.0
	for q: Vector3 in _points():
		c += pow(maxf(0.0, CLEAR - _clearance(q)), 2.0) * 20.0
	var fn := _a.rig.bones[&"foot_l"] as Node3D
	var ankle := fn.global_position / S - _seat
	c += (ankle - ANKLE).length_squared()
	# Heel down: the foot's sole points forward and a little up, not down.
	var toe_dir := (fn.global_transform.basis * Vector3(0.0, -1.0, 1.0)).normalized()
	c += maxf(0.0, -toe_dir.y - 0.05) * 6.0
	# Knee forward of the hip (a rider's thigh runs forward, not back).
	var knee := (_a.rig.bones[&"lower_leg_l"] as Node3D).global_position / S - _seat
	var hip := (_a.rig.bones[&"upper_leg_l"] as Node3D).global_position / S - _seat
	c += maxf(0.0, hip.z + 0.8 - knee.z) * 2.0
	return c


func _detail(p: Dictionary, leg: Array) -> String:
	_place(p, leg)
	var worst := 9.0
	for q: Vector3 in _points():
		worst = minf(worst, _clearance(q))
	var fn := _a.rig.bones[&"foot_l"] as Node3D
	var ankle := fn.global_position / S - _seat
	var knee := (_a.rig.bones[&"lower_leg_l"] as Node3D).global_position / S - _seat
	return "min clearance %.2f vox, knee %s, ankle %s (want %s)" % [worst, knee, ankle, ANKLE]
