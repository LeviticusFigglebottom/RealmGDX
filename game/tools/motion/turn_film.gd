extends "res://tools/motion/jump_guard_film.gd"
## Lane prod-motion: eight townspeople and two guards in the real valley, from the side at 6 m: they stand, turn on the spot (a little,
## a quarter, half round), set off, stop and turn again. Beside them the numbers of the feet, by MotionProbe's rule.
##   godot --path game --fixed-fps 60 --script res://tools/motion/turn_film.gd -- out=<dir> [old=1 (the feet go round with the body)]
## turn_<n>.jpg: three people a sheet, a row each, a picture every few ticks.

const WHO := [["commoner", "m", "adult"], ["commoner", "f", "adult"], ["guard", "m", "adult"], ["commoner", "f", "elder"], ["farmer", "m", "adult"],
	["commoner", "m", "child"], ["priest", "m", "adult"], ["guard", "m", "adult"], ["merchant", "f", "adult"], ["commoner", "m", "elder"]]
## [from tick, faces (degrees; 0 = along the row, to the camera's right), walks (m/s)]
const DAY := [[0, 0.0, 0.0], [20, 35.0, 0.0], [70, 125.0, 0.0], [130, -55.0, 0.0], [200, 0.0, 1.35], [290, 0.0, 0.0], [330, 180.0, 0.0]]
const SHOTS := [18, 26, 32, 40, 72, 78, 84, 90, 100, 132, 138, 144, 152, 164, 204, 212, 220, 292, 300, 312, 334, 342, 352, 370]


func _run() -> void:
	var out := "user://turn"
	var old := false
	var only := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
		old = old or s == "old=1"
		if s.begins_with("only="):
			only = s.substr(5)                   # only=guard: these alone
	RigAnimator.turns_feet = not old
	DirAccess.make_dir_recursive_absolute(out)
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	lv.set("enable_autosave", false)
	root.add_child(lv)
	await _wait(150)
	var a: RigActor = lv.get("player_actor")
	(lv.get("player_ctrl") as PlayerController).input_enabled = false
	lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var world: ValleyWorld = lv.get("world")
	var at := _open_ground(world, a.global_position)
	world.teleport_player(a, at + Vector3(0, 0, 9.0))
	for c: Node in lv.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	await _wait(60)
	_own = Camera3D.new()
	_own.fov = 24.0
	root.add_child(_own)
	_own.make_current()
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var rows: Array = []
	for k in WHO.size():
		if only != "" and WHO[k][0] != only:
			continue
		var look := NpcAssembler.look_for({person_seed = 4000 + k * 37, lineage_seed = 5 + k, culture = &"hearthfolk", role = StringName(WHO[k][0]),
			wealth = &"common", sex = StringName(WHO[k][1]), age_band = StringName(WHO[k][2])}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
		root.add_child(rig)
		if WHO[k][0] == "guard":
			rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
		var an := RigAnimator.new(style)
		an.leg_k = rig.leg_k
		an.hips_rest = (rig.rest[&"hips"] as Vector3).y
		an.long_skirt = rig.long_skirt
		an.ready = false
		an.walk = WalkStyle.of(look, k, 0.0)
		var here := at
		var yaw := PI * 0.5
		var v := 0.0
		var row: Array = []
		for i in 90 + SHOTS[-1]:
			var n := i - 90                          # (the sculpted body is made on a worker)
			var now: Array = DAY[0]
			for d: Array in DAY:
				if n >= int(d[0]):
					now = d
			yaw = PathWalk.turn(yaw, PI * 0.5 - deg_to_rad(float(now[1])), 1.0 / 60.0, 7.0 if float(now[2]) > 0.0 else 4.0)
			v = move_toward(v, float(now[2]), (2.2 if float(now[2]) > 0.0 else 2.6) / 60.0)
			here += Vector3(sin(yaw), 0.0, cos(yaw)) * v / 60.0
			here.y = world.ground_y_at(here.x, here.z)
			rig.position = here
			rig.rotation.y = yaw
			an.speed = v
			an.local_vel = Vector3(0.0, 0.0, v)
			an.heading = yaw
			rig.set_pose(NpcAssembler.apply_posture(an.evaluate(1.0 / 60.0), look, false, 7.0, rig.bearing_of(look)))
			var mid := here + Vector3(0.0, 0.85, 0.0)
			_own.look_at_from_position(mid + Vector3(0.0, 0.55, 6.0), mid)
			await process_frame
			if n in SHOTS and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var w := im.get_height() * 11 / 20
				im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, im.get_height()))
				im.resize(165, 300, Image.INTERPOLATE_LANCZOS)
				row.append(im)
		if not row.is_empty():
			rows.append(row)
		print("DONE ", k)
		rig.free()
		if rows.size() == 3:
			_sheet(rows, "%s/turn_%d%s.jpg" % [out, k / 3, "_old" if old else ""])
			rows = []
	if not rows.is_empty():
		_sheet(rows, "%s/turn_%s%s.jpg" % [out, only if only != "" else str((WHO.size() - 1) / 3), "_old" if old else ""])
	quit()
