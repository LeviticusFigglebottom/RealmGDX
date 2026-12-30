extends "res://tools/motion/jump_guard_film.gd"
## Lane prod-motion: the acts of a person among the foes (PersonActs), a row each, twelve moments from start to end, seen from
## before and a little aside at 5 m; the second row of each from her left side.
## The quay's edge, the table with a book, the seat and the shelf stand where the acts reckon with them. only=<act,...>
##   godot --path game --fixed-fps 60 --script res://tools/motion/acts_film.gd -- out=<dir>

const ACTS := [[&"chain", 1.6], [&"hook_stuck", 2.4], [&"swings_over", 1.1], [&"hook", 1.8], [&"sits", 6.6], [&"gets_up", 1.8], [&"wades", 2.2],
	[&"hangs", 2.4], [&"pulled_up", 1.5], [&"lets_go", 2.5]]
## Fear and a wound (FearActs): [what, seconds, pace]; the last third of each he goes back to standing.
const FEARS := [[&"startled", 1.2, 0.0], [&"begs", 2.4, 0.0], [&"flees", 4.6, 4.3], [&"hurt", 1.8, 0.0], [&"hurt_walks", 1.8, 1.4]]


func _run() -> void:
	var out := "user://acts"
	var only := PackedStringArray()
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
		elif s.begins_with("only="):
			only = s.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1200, 900))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(20, 20)
	floor_.mesh = pl
	root.add_child(floor_)
	_own = Camera3D.new()
	_own.fov = 32.0
	root.add_child(_own)
	_own.make_current()
	var look := NpcAssembler.look_for({person_seed = 77, lineage_seed = 5, culture = &"hearthfolk", role = &"merchant",
		wealth = &"common", sex = &"f", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	rig.hold(&"weapon_r", WeaponKit.make_archetype("arming_sword"))
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.leg_k = rig.leg_k
	an.hips_rest = (rig.rest[&"hips"] as Vector3).y
	an.long_skirt = rig.long_skirt
	for i in 120:
		rig.set_pose(an.evaluate(1.0 / 60.0))
		await process_frame
	var props := {&"quay": [[Vector3(0, 0.5, 1.2), Vector3(3, 1.0, 2.0)]], &"room": [[Vector3(0, 0.72, 0.52), Vector3(1.2, 0.06, 0.6)],
		[Vector3(0, 0.77, 0.36), Vector3(0.34, 0.04, 0.24)], [Vector3(0.25, 0.83, 0.38), Vector3(0.09, 0.16, 0.09)]]}
	var sets := {}
	for k: StringName in props:
		sets[k] = Node3D.new()
		root.add_child(sets[k])
		for q: Array in props[k]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = q[1]
			mi.mesh = bm
			mi.position = q[0]
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(0.45, 0.36, 0.28)
			mi.material_override = mt
			(sets[k] as Node3D).add_child(mi)
	for act: Array in ACTS + FEARS:
		if not only.is_empty() and not only.has(String(act[0])):
			continue
		var rows: Array = []
		var quay: bool = act[0] in [&"hangs", &"pulled_up", &"lets_go"]
		(sets[&"quay"] as Node3D).visible = quay
		(sets[&"room"] as Node3D).visible = act[0] in [&"sits", &"gets_up"]
		floor_.position.y = -1.9 if quay else 0.0
		(rig.held(&"weapon_r") as Node3D).visible = act[0] in [&"chain", &"wades"]
		for from: Vector3 in [Vector3(1.8, 1.5, 4.6), Vector3(5.0, 1.3, 0.4)]:
			var row: Array = []
			var n := int(float(act[1]) * 60.0)
			for i in n + 1:
				var fears := act.size() > 2
				if fears:
					var on := i < n * 2 / 3
					an.fear = act[0] if on and not String(act[0]).begins_with("hurt") else &""
					an.hurt = on and String(act[0]).begins_with("hurt")
					an.speed = float(act[2])
					an.local_vel = Vector3(0.0, 0.0, an.speed)
				else:
					an.sit = &"sit" if act[0] == &"sits" or act[0] == &"gets_up" and i < n * 0.18 else &""
					an.speed = 0.7 if act[0] == &"wades" else 0.0
					an.local_vel = Vector3(0.0, 0.0, an.speed)
					if i == 0 and an.sit != &"":
						for k in 90:
							an.evaluate(1.0 / 60.0)
				var pose := an.evaluate(1.0 / 60.0)
				if not fears:
					PersonActs.lay(pose, act[0], float(i) / n, i / 60.0)
				rig.transform = Transform3D.IDENTITY if fears else PersonActs.placed(Transform3D.IDENTITY, act[0], float(i) / n)
				rig.set_pose(pose)
				_own.look_at_from_position(Vector3(5.6, 1.9, -1.2) if quay and from.x > 4.0 else (Vector3(3.4, 1.8, -3.6) if quay else from), Vector3(0, 0.95, 0))
				await process_frame
				if i % maxi(1, n / 12) == 0 and row.size() < 13 and DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					var im := root.get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					var w := im.get_height() * 4 / 5
					im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, im.get_height()))
					im.resize(240, 300, Image.INTERPOLATE_LANCZOS)
					row.append(im)
			if not row.is_empty():
				rows.append(row)
		if not rows.is_empty():
			_sheet(rows, "%s/%s.jpg" % [out, act[0]])
		print("DONE ", act[0])
	quit()
