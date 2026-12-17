extends SceneTree
## Lane creatures: where the new rider's feet and fists are, for HorseBody's _ball_of. Prints the foot and
## hand meshes' bounds in their bones' axes (voxels) and, at each gait, the sole against the iron's tread.
##   godot --headless --path game --script res://tools/creatures/ride_probe.gd

const S := 1.0 / 16.0
const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var floor := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	fs.shape = box
	fs.position = Vector3(0.0, -0.5, 0.0)
	floor.add_child(fs)
	stage.add_child(floor)
	var hb := HorseBody.new()
	stage.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", HorseTerrain.new(), false)
	hb.place(Vector3.ZERO, 0.0)
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3(1.3, 0, 0), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.standalone = false
	for i in 30:
		a.tick(DT)
	await process_frame
	print("figure: ", a.rig.figure, " leg_k ", a.rig.leg_k, " physique ", a.rig.desc.get("physique"))
	for b: StringName in [&"hips", &"upper_leg_l", &"lower_leg_l", &"foot_l", &"hand_l"]:
		print("rest %s %s (vox) at %s" % [b, (a.rig.rest[b] as Vector3) / S, (a.rig.bones[b] as Node3D).global_position / S])
	for b: StringName in [&"foot_l", &"foot_r", &"hand_l", &"hand_r"]:
		var m: ArrayMesh = a.rig.figure.bone_mesh(b) if a.rig.figure != null else null
		if m == null:
			print("no mesh for ", b)
			continue
		var vs := PackedVector3Array()
		for s in m.get_surface_count():
			vs.append_array(m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var bb := AABB(vs[0], Vector3.ZERO)
		for v in vs:
			bb = bb.expand(v)
		print("mesh %s: lo %s hi %s (vox)" % [b, bb.position / S, bb.end / S])
		var low := AABB()
		var any := false
		for v in vs:
			if v.y < bb.position.y + 0.3 * S:
				low = low.expand(v) if any else AABB(v, Vector3.ZERO)
				any = true
		print("  sole band: lo %s hi %s" % [low.position / S, low.end / S])
	a.command(&"sit", {"pose": &""})
	a.carrier = hb
	hb.rider = a
	hb.mode = &"ridden"
	hb._place_rider()
	for g: Array in [["halt", Vector3.ZERO, false, false], ["walk", Vector3(0, 0, 1), false, true], ["trot", Vector3(0, 0, 1), false, false], ["gallop", Vector3(0, 0, 1), true, false]]:
		a.command(&"move", {"dir": g[1], "sprint": g[2]})
		a.command(&"crouch", {"on": g[3]})
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		var foot_lo := lo
		var foot_hi := hi
		for i in 300:
			a.tick(DT)
			hb.tick(DT)
			hb.animate(DT)
			await process_frame
			if i < 150:
				continue
			var inv := hb.rig.global_transform.affine_inverse()
			var f := inv * (a.rig.bones[&"foot_l"] as Node3D).global_transform
			var tread := hb.rig.point("stirrup_l")
			var in_foot := f.affine_inverse() * tread / S
			lo = lo.min(in_foot)
			hi = hi.max(in_foot)
			foot_lo = foot_lo.min(f.origin / S)
			foot_hi = foot_hi.max(f.origin / S)
		print("%s (%s): tread point in foot bone axes %s .. %s; ankle in her frame %s .. %s; hip %s knee %s (vox); pulled %s" % [g[0], hb.gait, lo, hi, foot_lo, foot_hi, hb.rig.global_transform.affine_inverse() * (a.rig.bones[&"upper_leg_l"] as Node3D).global_position / S, hb.rig.global_transform.affine_inverse() * (a.rig.bones[&"lower_leg_l"] as Node3D).global_position / S, hb.rig.pulled])
	quit(0)
