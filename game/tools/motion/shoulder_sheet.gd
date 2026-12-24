extends SceneTree
## Lane prod-motion: the shoulders from near, in every way of holding things: is the arm joined to the trunk?
##   godot --path game --fixed-fps 60 --script res://tools/motion/shoulder_sheet.gd -- out=<dir> [who=owner,plate,...] [kit=arming_sword,...]
## Writes <who>_<kit>.jpg: a row a pose (stance, guard, the blow raised, the blow landing, drawn or aimed), and from the left:
## front, right side, back, left side, three quarters from the right, three quarters from the left, and from behind where the
## game's own camera stands.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const VIEWS := [0.0, 90.0, 180.0, -90.0, 40.0, -40.0]
const KITS := ["arming_sword", "recurve_bow", "spell_staff", "bastard_longsword", "halberd", "crossbow"]
const RANGED := ["recurve_bow", "crossbow", "spell_staff"]
const POSES := ["ready", "block", "raised", "landing"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {"out": "user://shoulders", "who": "shirt,traveller", "kit": ",".join(KITS), "pose": ",".join(POSES)}
	for s: String in OS.get_cmdline_user_args():
		args[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(args.out)
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.92, 0.30, 0.75)      # what shines through a gap is seen
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.8
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -25, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 17.0
	root.add_child(cam)
	cam.make_current()
	for who: String in String(args.who).split(","):
		for kit: String in String(args.kit).split(","):
			var w: Dictionary = (Sheet.PEOPLE[who] as Dictionary).duplicate()
			w.arch = kit if kit != "unarmed" else ""
			if kit.contains("+"):
				w.arch = kit.get_slice("+", 0)
				w.shield = kit.get_slice("+", 1)
			elif int(WeaponMeshFactory.ARCHETYPE_HANDS.get(kit, 1)) >= 2 or kit in ["unarmed", "crossbow"]:
				w.shield = ""
			var a := Sheet.dressed(root, w)
			await _go(a, 100)
			var rows: Array = []
			for pose: String in (("ready,up,level,down" if kit in RANGED and not args.has("poses") else String(args.pose))).split(","):
				await take(a, pose)
				var cells: Array[Image] = []
				var y := (a.rig.bones[&"upper_arm_r"] as Node3D).global_position.y
				cam.look_at_from_position(Vector3(0, y + 0.05, 4.6), Vector3(0, y - 0.08, 0))
				for v: float in VIEWS:
					a.rotation.y = deg_to_rad(v)
					for i in 3:
						await process_frame
					await RenderingServer.frame_post_draw
					var img := root.get_texture().get_image()
					var h := img.get_height()
					var cell := img.get_region(Rect2i((img.get_width() - h) / 2, 0, h, h))
					cell.resize(480, 480, Image.INTERPOLATE_LANCZOS)
					cells.append(cell)
				a.rotation.y = 0.0
				cam.fov = 60.0
				cam.look_at_from_position(Vector3(0.5, 2.1, -3.3), Vector3(0.0, y - 0.1, 0))
				for i in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var game := root.get_texture().get_image()
				var g := game.get_region(Rect2i((game.get_width() - 480) / 2, (game.get_height() - 480) / 2, 480, 480))
				cells.append(g)
				cam.fov = 17.0
				a.rotation.y = 0.0
				rows.append(cells)
				a.fsm.set_block(false)
				a.fsm.release_attack()
				a.rig.stowed = false
				a.anim.set(&"stowed", false)
				a.anim.aim_pitch = 0.0
				a.anim.bow_draw_weight = 0.0
				if a.weapon != null and a.weapon.has_method(&"set_draw_amount"):
					a.weapon.call(&"set_draw_amount", 0.0)
				await _go(a, 100)
			var sheet := Image.create(480 * (VIEWS.size() + 1), 480 * rows.size(), false, (rows[0] as Array)[0].get_format())
			for r in rows.size():
				for i in VIEWS.size() + 1:
					sheet.blit_rect(rows[r][i], Rect2i(0, 0, 480, 480), Vector2i(i, r) * 480)
			sheet.save_jpg("%s/%s_%s.jpg" % [out, who, kit], 0.9)
			print("shoulder sheet ", who, " ", kit)
			a.queue_free()
			await process_frame
	quit()


## Brings him into the pose and leaves him there (nothing ticks him while he is looked at).
func take(a: RigActor, pose: String) -> void:
	a.anim.ready = true
	match pose:
		"block":
			a.fsm.set_block(true)
			await _go(a, 50)
		"away":
			a.anim.ready = false
			a.rig.stowed = true
			a.anim.set(&"stowed", true)
			await _go(a, 150)
		"up", "level", "down":
			a.anim.aim_pitch = deg_to_rad({"up": 40.0, "level": 0.0, "down": -30.0}[pose])
			if a.weapon.has_method(&"set_draw_amount"):
				for i in 60:
					a.anim.bow_draw_weight = minf(i / 30.0, 1.0)
					a.weapon.call(&"set_draw_amount", minf(i / 30.0, 1.0))
					await _go(a, 1)
			else:
				a.fsm.begin_attack(&"right", true, false)
				await _go(a, 110)
		"raised", "landing":
			a.fsm.begin_attack(&"overhead", false, false)
			for i in 120:
				await _go(a, 1)
				if a.fsm.state == ActionFSM.State.ACTIVE:
					break
				if pose == "raised" and a.fsm.state == ActionFSM.State.WINDUP and a.fsm.clip_t > 0.85 * float(a.style.clip(a.fsm.clip).get("windup", 0.3)):
					break
			if pose == "landing":
				await _go(a, 4)
		_:
			await _go(a, 60)


func _go(a: RigActor, ticks: int) -> void:
	for i in ticks:
		a.fsm.tick(1.0 / 60.0)
		a._pose(a.anim.evaluate(1.0 / 60.0))
		await process_frame
