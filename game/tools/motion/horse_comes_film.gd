extends "res://tools/motion/walk_film.gd"
## The horse whistled for, filmed on the highroad east of Belorgard: from behind his shoulder and through his own eyes. She comes from ahead,
## from behind and from the side; one picture every `every` frames until she stands and he has mounted with E.
##   godot --path game --fixed-fps 60 --script res://tools/motion/horse_comes_film.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir>
## Writes <tp|fp>_<from>_<n>.jpg and COMES lines.


func _belorgard(_ai: AiDirector) -> void:
	var pts: PackedVector2Array = _world.get_road_splines()["east_caravan_highroad"]
	var i0 := 0
	while i0 < pts.size() - 3 and pts[i0].x < 45.0:
		i0 += 1
	var c := pts[i0]
	var d := (pts[i0 + 1] - c).normalized()
	_put(c, d)
	await _landed()
	_hour(12.5)
	_pc.set("input_enabled", false)
	var vm := ValleyMounts.of(_lv)
	vm.grant_horse(0)
	var hb := vm.body(0)
	for eye: StringName in [&"tp", &"fp"]:
		if "eye=fp" in OS.get_cmdline_user_args() and eye == &"tp":
			continue
		for row: Array in [["ahead", Vector2(0, 18)], ["behind", Vector2(0, -16)], ["side", Vector2(7, 5)]]:
			if "only=ahead" in OS.get_cmdline_user_args() and row[0] != "ahead":
				continue
			if hb.rider != null:
				vm.dismount(0, true)
				await _seconds(1.0)
			_put(c, d)
			_rider.move_dir = Vector3.ZERO
			_rider.rotation.y = _rider.face_yaw
			_pc.call("set_view", eye)
			var off: Vector2 = row[1]                          # to his right, ahead
			var q := d * off.y + Vector2(-d.y, d.x) * off.x
			var at := Vector3(c.x + q.x, 0.0, c.y + q.y)
			hb.mode = &"idle"
			hb.place(at, atan2(-q.x, -q.y))
			await _seconds(0.8)
			var r := vm.call_horse(0)
			var near := INF
			var n := 0
			var i := 0
			var after := 0
			while i < 900 and after < 130:
				await process_frame
				near = minf(near, HorseComes.off(_rider.global_position, hb.global_position, hb.heading) - 0.58)
				if hb.mode != &"called":
					after += 1
				if after == 20:
					print("COMES %s %s: stands after %.1f s, %.2f m between them at the least; E: %s" % [eye, row[0], i / 60.0, near, vm.can_mount(0)])
					vm.try_interact(0)
				if i % 24 == 0 or after > 16 and after % 10 == 0:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(_out.path_join("%s_%s_%02d.jpg" % [eye, row[0], n]), 0.9)
					n += 1
				i += 1
			if after < 130:
				print("COMES %s %s: NOT THERE (%s)" % [eye, row[0], r])
