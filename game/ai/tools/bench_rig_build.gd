extends SceneTree
## Times the parts of one crowd rig build (look, description, VoxelRig.build) for the AI director's frame budget.
##   godot --headless --path game --script res://ai/tools/bench_rig_build.gd

func _initialize() -> void:
	var tl := 0
	var td := 0
	var tb := 0
	var n := 12
	for i in n:
		var t0 := Time.get_ticks_usec()
		var look := NpcAssembler.look_for({person_seed = 7919 + i * 31, lineage_seed = i + 1, culture = &"hearthfolk", role = &"commoner",
			wealth = &"common", sex = &"m" if i % 2 == 0 else &"f", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var t1 := Time.get_ticks_usec()
		var desc := NpcAssembler.build_rig_desc(look)
		var t2 := Time.get_ticks_usec()
		var rig := CrowdRig.from_desc(desc, RigBake.material(), null)
		var t3 := Time.get_ticks_usec()
		tl += t1 - t0
		td += t2 - t1
		tb += t3 - t2
		print("rig %d: look %.1f ms, desc %.1f ms, build %.1f ms" % [i, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0])
		rig.free()
	print("mean: look %.1f desc %.1f build %.1f ms" % [tl / 1000.0 / n, td / 1000.0 / n, tb / 1000.0 / n])
	quit()
