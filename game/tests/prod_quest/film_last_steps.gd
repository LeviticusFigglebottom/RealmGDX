extends "res://tests/prod_quest/test_hurt_on_the_way.gd"
## Pictures, no test: on the hillside below the crag there is no room beside the mare; he presses the key once, she takes the few
## steps by herself and he gets off there.
##   godot --path game --script res://tests/prod_quest/film_last_steps.gd -- shots=<dir>

const TIGHT: Array[Vector3] = [Vector3(-21.2, 0.0, 122.7), Vector3(-63.08, 0.0, 144.42)]
const HEADS: Array[float] = [-0.42, 0.785]


func _rein_room(mo: ValleyMounts) -> void:
	var shots := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.trim_prefix("shots=")
	mo.grant_horse(s, "bramble", "earned")
	mo.saddle_horse(s)
	await _frames(20)
	var hb := mo.body(s, "bramble")
	for t in TIGHT.size():
		var c := TIGHT[t]
		await _stand(Vector2(c.x + 1.5, c.z))
		c.y = float(mo.terrain.ground_y(c.x, c.z))
		hb.place(c, HEADS[t])
		mo.mount(s, "bramble")
		await _frames(240)
		hb.place(c, HEADS[t])
		v.player_ctrl.cam_yaw = HEADS[t] + PI * 0.75
		await _frames(30)
		print("FILM %d: room beside her %s, prompt '%s'" % [t, mo.dismount_spot(s) != Vector3.INF, mo.prompt_for(s)])
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_E
			e.physical_keycode = KEY_E
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(2)
		var n := 0
		for i in 240:
			await process_frame
			if i % 12 == 0 and shots != "" and DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_jpg(shots.path_join("steps%d_%02d.jpg" % [t, n]), 0.88)
				n += 1
		print("FILM %d: in the saddle %s, she went %.1f m" % [t, mo.is_mounted(s), hb.global_position.distance_to(c)])
		if mo.is_mounted(s):
			mo.dismount(s, true)
		await _frames(120)
