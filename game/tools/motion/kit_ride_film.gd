extends "res://tools/motion/ride_film.gd"
## The owner's own way of going: sword, shield, bow and cloak all on him at once, and up into the saddle, a walk, a gallop and
## down again; before it a run and a leap on foot (a horse in this game does not jump). From beside him and from behind, thirty pictures a second, as jpg.
##   godot --path game --fixed-fps 60 --script res://tools/motion/kit_ride_film.gd -- out=<dir> only=root
## acts=up,trot: these alone; eyes=side,back,own: from there alone (own: the player's own camera); bare: nothing but the cloak on him;
## board=kite_shield, or a shield by its name (shd.round).
## <dir>/<act>_<side|back|own>_<nnn>.jpg

const ACTS := [["leap", 2.0], ["up", 2.6], ["walk", 2.4], ["trot", 2.4], ["canter", 2.4], ["gallop", 2.4], ["down", 2.6]]


func _root() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	var a: RigActor = lv.player_actor
	var acts := PackedStringArray()
	var eyes := PackedStringArray(["side", "back"])
	var board := "heater_shield"
	var bare := "bare" in OS.get_cmdline_user_args()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("acts="):
			acts = arg.substr(5).split(",")
		elif arg.begins_with("eyes="):
			eyes = arg.substr(5).split(",")
		elif arg.begins_with("board="):
			board = arg.substr(6)
	if not bare:
		lv.call("action_equip_weapon_in_slot", 2, "recurve_bow", "steel", "")
		await _frames(30)
		lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", board)
	a.rests_arms = true
	await _frames(300)
	for s: StringName in a.rig.sockets:
		for c in (a.rig.sockets[s] as Node3D).get_children():
			if c is Node3D:
				print("KIT %s: %s %s" % [s, c.name, c.get_meta(&"archetype", c.get_meta(&"model", ""))])
	var way := _run_of(0.0)
	var from: Vector2 = way[0]
	var yaw := float(way[1])
	for eye: String in eyes:
		for act: Array in ACTS:
			if acts.is_empty() or String(act[0]) in acts:
				await _act(vm, hb, a, from, yaw, eye, act[0], act[1])
	_keys([])


func _act(vm: ValleyMounts, hb: HorseBody, a: RigActor, from: Vector2, yaw: float, eye: String, act: String, secs: float) -> void:
	var on_foot := act == "up"
	if on_foot:
		hb.place(_ground(from.x, from.y), yaw)
		_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
		await _frames(300)                       # (the country there is laid first, behind a picture)
		print("up: %s" % vm.mount(lv.local_slot, "bramble"))
	elif act in ["walk", "trot", "canter", "gallop"]:
		hb.winded = act == "canter"
		hb.place(_ground(from.x, from.y), yaw)
		hb.stamina = 45.0 if act == "canter" else 100.0
		hb.speed = MountData.gait_speed(StringName(act))
		hb.sprint_t = 5.0
		for i in 50:
			_go(hb, act, yaw)
			await process_frame
	elif act == "leap":
		hb.place(_ground(from.x, from.y) + Vector3(cos(yaw), 0.0, -sin(yaw)) * 6.0, yaw)
		_stand(_ground(from.x, from.y), yaw)
		for i in 50:
			_go(hb, "gallop", yaw)
			await process_frame
	else:
		_keys([])
		await _frames(150)
		print("down: %s" % vm.dismount(lv.local_slot))
	var side := _clear((hb if act != "leap" else a).global_position + hb.forward() * 4.0 + Vector3(0, 1.3, 0), yaw + PI * 0.5, 5.0, 0.3) if eye == "side" else yaw + PI - 0.5
	for i in int(secs * 60.0):
		if act in ["walk", "trot", "canter", "gallop", "leap"]:
			_go(hb, "gallop" if act == "leap" else act, yaw)
		if act == "leap" and i in [10, 14]:
			_press_jump(i == 10)
		var at := (a.global_position if act == "leap" else TickSmooth.at(hb).origin if act != "down" else a.global_position.lerp(hb.global_position, 0.6)) + Vector3(0.0, 1.35, 0.0)
		if eye == "own":
			lv.player_ctrl.cam.make_current()
		else:
			_look(at, side, 4.4, 0.5, 44.0)
		await process_frame
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			img.save_jpg(_out.path_join("%s_%s_%03d.jpg" % [act, eye, i / 2]), 0.85)
	print("  %s %s: %.1f m/s %s" % [act, eye, hb.speed, hb.gait])


func _go(hb: HorseBody, gait: String, yaw: float) -> void:
	lv.player_ctrl.cam_yaw = yaw + PI
	if gait == "walk":
		_keys([&"move_forward"] if hb.speed < MountData.gait_speed(&"walk") else [])
	elif gait == "trot":
		_keys([&"move_forward"])
	else:
		_keys([&"move_forward", &"sprint"])


func _press_jump(on: bool) -> void:
	if on:
		Input.action_press(&"jump")
	else:
		Input.action_release(&"jump")
