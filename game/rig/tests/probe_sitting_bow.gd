extends "res://rig/tests/test_at_ease.gd"
## How a bow hangs on one who sits on the ground, by how far it turns (VoxelRig.bow_slant): numbers for a decision, no verdict (every line is a FAIL line).
## Run: godot --headless --path game --script res://rig/tests/probe_sitting_bow.gd

const SHORT_BOW := {body = "fem", build = "lean", height = "short", dress = "ranger", skin = "umber", hair = "short", arch = "recurve_bow", shield = ""}


func _run() -> void:
	FigureModel.enabled = true
	await process_frame
	var men := {"short": SHORT_BOW, "small": (PEOPLE["small"] as Dictionary).merged({arch = "recurve_bow", shield = ""}, true),
		"small kite": (PEOPLE["small"] as Dictionary).merged({arch = "arming_sword", shield = "kite_shield", back = "recurve_bow"}, true),
		"robe": (PEOPLE["robe"] as Dictionary).merged({arch = "recurve_bow", shield = ""}, true)}
	for who: String in men:
		var a := Sheet.dressed(root, men[who])
		a.anim.ready = false
		_step(a, 20)
		for i in 600:
			if a.rig.figure != null and a.rig.figure.ok:
				break
			await process_frame
		a.rig.stowed = true
		a.anim.stowed = true
		_state(a, "sit")
		_step(a, 120)
		for by: float in [0.0, 0.3, 0.55, 0.8, 1.05, -0.3, -0.55, -0.8, -1.2]:
			VoxelRig.bow_slant = by
			var said := ""
			for f in 12:
				_step(a, 7)
				await process_frame
				for place: StringName in [&"arms_back", &"stow_back", &"shield_back"]:
					var at := a.rig.sockets.get(place) as Node3D
					if at == null or at.get_child_count() == 0:
						continue
					for it: Node3D in at.get_children():
						if it.is_queued_for_deletion():
							continue
						var t := _touch(a, it, &"torso", Vector3.FORWARD)
						if f == 11:
							said += "%s %s off %.1f low %.1f, socket moved %s; " % [place, it.get_meta(&"archetype", it.name), t.x * 100.0, t.y * 100.0,
								(at.position - (at.get_meta(&"seat", at.position) as Vector3)).snappedf(0.01)]
			print("  [FAIL] BOW %s by %.2f :: %s" % [who, by, said])
		a.queue_free()
		await process_frame
	quit(1)
