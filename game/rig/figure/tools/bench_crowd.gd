extends SceneTree
## What a drawn person costs the main thread, step by step, the way SettlementCrowd draws one: microseconds a person and
## step, for people who stand and people who walk, near (the living face, hair and skirt) and far.
##   REALM_FIGURES=1 godot --headless --path game --script res://rig/figure/tools/bench_crowd.gd -- [n=24] [frames=240] [script]
## script: the skin's bones set the script's way, not the library's.
## Headless: what the renderer itself does with a bone is not in it.

const STEPS: Array[String] = ["evaluate", "posture", "resident pose", "manners", "set_pose", "legs_on", "figure_step", "hands", "face", "sync moved", "sync still"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 24
	var frames := 240
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.get_slice("=", 1))
		elif s.begins_with("frames="):
			frames = int(s.get_slice("=", 1))
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	VoxelRig.use_bones = not OS.get_cmdline_user_args().has("script")
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var rigs: Array = []
	var roles := [&"commoner", &"farmer", &"smith", &"merchant", &"guard", &"priest", &"beggar", &"noble"]
	for i in n:
		var look := NpcAssembler.look_for({person_seed = 31 + i * 77, role = roles[i % 8], sex = &"m" if i % 2 == 0 else &"f",
			culture = [&"hearthfolk", &"wellfolk", &"fenfolk"][i % 3]}, {culture = [&"hearthfolk", &"wellfolk", &"fenfolk"][i % 3], wealth = &"common", variety = 1.0, gore = "low"})
		var rd := NpcAssembler.build_rig_desc(look)
		rd["figure_model"] = FigureModel.make(rd, true)
		var rig := CrowdRig.from_desc(rd, null, null)
		root.add_child(rig)
		rig.set_process(false)
		var an := RigAnimator.new(style)
		an.on_floor = true
		rigs.append([rig, an, look])
	await process_frame
	for walking: bool in [false, true]:
		for near: bool in [true, false]:
			var us := {}
			for r: Array in rigs:
				(r[0] as VoxelRig)._use_full(near)
				(r[0] as VoxelRig)._face_of = null
			for f in frames + 30:
				if f == 30:
					us.clear()                 # the first ones settle
				for w: String in STEPS:
					if w == "legs_on" and not walking or w == "face" and not near:
						continue
					var t := Time.get_ticks_usec()
					for r: Array in rigs:
						var rig: CrowdRig = r[0]
						match w:
							"evaluate":
								r[1].speed = 1.3 if walking else 0.0
								r[1].local_vel = Vector3(0, 0, r[1].speed)
								r.resize(4)
								r[3] = r[1].evaluate(1.0 / 60.0)
							"posture": r[3] = NpcAssembler.apply_posture(r[3], r[2], false, 7.0, rig.bearing_of(r[2]) if VoxelRig.use_bones else null)
							"resident pose": ResidentPoses.apply(r[3], &"", f / 60.0, rig.leg_drop_m)
							"manners":
								if not walking:
									IdleManners.apply(r[3], r[2], f / 60.0, true, true)
							"set_pose": rig.set_pose(r[3])
							"legs_on": r[1].legs_on(rig, 1.0 / 60.0)
							"figure_step": rig._figure_step()
							"hands": rig._hands_step()
							"face": rig._face_step()
							"sync moved": rig.sync_skin(1.0 / 60.0)
							"sync still": rig.sync_skin(0.0)
					us[w] = int(us.get(w, 0)) + Time.get_ticks_usec() - t
				if f % 20 == 0:
					await process_frame
			var line := PackedStringArray()
			var all := 0.0
			for w: String in us:
				var each := float(us[w]) / frames / n
				line.append("%s %.1f" % [w, each])
				if w not in ["sync still", "legs_on"]:
					all += each
			print("CROWD %s %s: %.0f us a person a posed frame | %s" % ["walking" if walking else "standing", "near" if near else "far", all, ", ".join(line)])
	quit()
