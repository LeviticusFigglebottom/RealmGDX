extends SceneTree
## Probe: where the weapon's Base and Tip sit (actor frame: x left, y up, z forward; metres) in each
## attack key pose of RigStyleDefaults (not the .tres), for tuning swing heights.
##   godot --headless --path spikes/rig --script res://tools/pose_probe.gd [-- heavy]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena := RigArena.new()
	root.add_child(arena)
	var fam := &"heavy" if "heavy" in OS.get_cmdline_user_args() else &"blade"
	var st := RigStyleDefaults.make(&"default")
	var p := RigWorld.spawn_player(arena, Vector3.ZERO, 0.0, arena.mat, arena.glow)
	p.set_physics_process(false)
	p.set_family(fam)
	await process_frame
	for d in [&"right", &"left", &"overhead", &"thrust"]:
		for k in [&"wind", &"mid", &"end"]:
			var n := StringName("%s_%s_%s" % [fam, d, k])
			var src: Dictionary = st.pose(n)
			var pose := {}
			for b in src:
				var v: Vector3 = src[b]
				pose[b] = v / 16.0 if b == &"hips_offset" else Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
			p.rig.set_pose(pose)
			var inv := p.global_transform.affine_inverse()
			var b0: Vector3 = inv * (p.weapon.get_node("Base") as Node3D).global_position
			var t0: Vector3 = inv * (p.weapon.get_node("Tip") as Node3D).global_position
			var h: Vector3 = inv * (p.rig.bones[&"hand_r"] as Node3D).global_position
			print("%-22s hand %s  base %s  tip %s" % [n, _f(h), _f(b0), _f(t0)])
	quit()


func _f(v: Vector3) -> String:
	return "(%5.2f %5.2f %5.2f)" % [v.x, v.y, v.z]
