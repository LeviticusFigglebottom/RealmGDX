extends "res://tests/w_travel/test_w_stall_day_live.gd"
## Cloud W: pictures of the day he stands behind his own stall, for the PC and for a look by software (llvmpipe / NOT GPU-verified).
## Needs a display. SHOT_DIR: where the pictures go. HARNESS: the hour, the way and the walk up are given.
##   SHOT_DIR=/tmp/shots godot --path game --script res://tests/w_travel/shot_w_stall_day.gd


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OS.get_environment("SHOT_DIR").path_join(name + ".png"))
	print("  shot ", name, " ", img.get_size())


## Set-up shots from where a passer-by would stand: a camera of its own.
func _from(eye: Vector3, at: Vector3, name: String) -> void:
	var was := root.get_viewport().get_camera_3d()
	var c := Camera3D.new()
	root.add_child(c)
	c.global_position = eye
	c.look_at(at)
	c.fov = 60.0
	c.make_current()
	await p.frames(3)
	await _snap(name)
	if is_instance_valid(was):
		was.make_current()
	c.queue_free()


func _run() -> void:
	p = QP.new(self, "stall_shot")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(20)
	for _i in 4000:                              # with a display the loading card stands until the land is there
		var l := FlagonDoor.launcher_of(p.v)
		if l == null or not l.has_method(&"is_veiled") or not bool(l.call(&"is_veiled")):
			break
		await p.frames(1)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	# By software a frame takes seconds: the way to the reeve and the walk to the table are left out.
	ValleyOrientation.pass_minutes(p.v, posmod(10 * 60 - posmod(ValleyOrientation.visible_minute(p.v), DAY), DAY))
	await p.frames(4)
	var stand := tl.handlers["stand"] as TownStand
	stand._take(tl, p.v, "valley")
	await p.set_down(600.0)
	for _i in 60:
		if not p.v.world.is_held(p.v.player_actor):
			break
		await p.frames(1)
	await p.frames(12)
	for g: StringName in [&"grain", &"cloth", &"iron", &"luxury"]:
		p.v.session.surfaces.credit_goods(p.v.local_slot, g, 4)
	p.v.session.purse.reconcile(p.v.local_slot)
	for g: String in ["grain", "cloth", "iron", "luxury"]:
		tl.choose(p.v, "stand:add:" + g)
	tl.choose(p.v, "stand:ask:cloth")
	await p.frames(6)
	await _snap("lay_card")
	tl.choose(p.v, "stand:begin")
	await p.frames(3)
	await _snap("day_card")
	await p.close_all()
	await p.frames(3)
	for _i in 900:                                # the people walk up, a tenth of a second at a time
		if stand.comers != null:
			stand.comers._process(0.1)
	await p.frames(int(OS.get_environment("SHOT_WAIT")) if OS.get_environment("SHOT_WAIT") != "" else 60)
	await _snap("behind_table")
	var look: Dictionary = (tl.handlers["stand"] as TownStand).look
	print("  look ", look)
	var at: Vector3 = look["pos"]
	var yaw := float(look["yaw"])
	var out := Vector3(sin(yaw), 0.0, cos(yaw))
	var side := Vector3(out.z, 0.0, -out.x)
	await _from(at + out * 6.0 + side * 3.0 + Vector3(0, 2.6, 0), at + Vector3(0, 0.8, 0), "from_the_square")
	await _from(at + side * 7.0 + Vector3(0, 2.4, 0) + out, at + out + Vector3(0, 0.8, 0), "from_the_side")
	var ws := WeatherActs.sim_of(p.v)                # HARNESS: it rains, and he has covered what it would spoil
	ws.weather_state = "rain"
	ws.precipitation_bps = 6000
	TownStand.record(p.v.session, p.v.local_slot)["t"]["covered"] = true
	await p.frames(6)
	print("  under a cloth: ", TownStand.covered_now(TownStand.record(p.v.session, p.v.local_slot)["t"], WeatherActs.rain01(p.v) > 0.0))
	await _from(at + out * 6.0 + side * 3.0 + Vector3(0, 2.6, 0), at + Vector3(0, 0.8, 0), "in_the_rain")
	var sc := (tl.handlers["stand"] as TownStand).comers
	print("  comers ", sc.people if sc != null else [])
	quit(0)
