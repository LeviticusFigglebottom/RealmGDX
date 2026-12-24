extends "res://tests/qa/pt7/pr_arms.gd"
## The gauge of pr_arms.gd (air()) tried by itself, without the world: a figure at rest reads small, and with a hand and an arm
## moved off by 5 cm (planted) it reads the more.
const Sheet := preload("res://tools/motion/stand_sheet.gd")


func _run() -> void:
	VoxelRig.by_hand = true
	VoxelRig.use_bones = false
	FigureModel.enabled = true
	var w: Dictionary = (Sheet.PEOPLE["owner"] as Dictionary).duplicate()
	w.arch = "arming_sword"
	w.shield = "heater_shield"
	var a: RigActor = Sheet.dressed(root, w)
	for i in 900:
		await process_frame
		if i > 1 and a.rig.figure != null and a.rig._full:
			break
	for i in 60:
		a._pose(a.anim.evaluate(1.0 / 60.0))
	a.rig.sync_skin(0.0)
	print("[air] fb %s put %d shown %s skins %d" % [str(a.rig._fb), a.rig._put.size(), str(a.rig._shown), a.rig.skins.size()])
	for sk in a.rig.skins:
		var ar := sk.mesh.surface_get_arrays(0)
		var n := {}
		var b: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		for i in b.size() / 4:
			n[b[i * 4]] = int(n.get(b[i * 4], 0)) + 1
		print("[air] surfaces %d, vertices %d, bones %d, by bone %s" % [sk.mesh.get_surface_count(), (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), b.size(), str(n)])
	var t := Time.get_ticks_msec()
	print("[air] at rest %s in %d ms" % [str(air(a.rig)), Time.get_ticks_msec() - t])
	socket(a.rig)
	print("[air] heads %s" % var_to_str(heads))
	print("[air] head out of its socket at rest %s" % str(socket(a.rig)))
	var arm: Transform3D = a.rig._put[3]
	a.rig._put[3] = Transform3D(arm.basis, arm.origin + Vector3(0.05, 0, 0))
	print("[air] PLANTED, the right arm 5 cm out: %s" % str(socket(a.rig)))
	a.rig._put[3] = arm
	var hand := FigureOps.bone_index(a.rig._shown[&"hand_r"])
	var was: Transform3D = a.rig._put[hand]
	a.rig._put[hand] = Transform3D(was.basis, was.origin + (was.origin - a.rig.drawn_bone(4).origin).normalized() * 0.05)
	print("[air] PLANTED, the right hand 5 cm further out: %s" % str(air(a.rig)))
	quit(0)
