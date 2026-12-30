extends SceneTree
## Pictures of weather that comes (cloud WE, docs/cloud/we/afar.md), no gate: New Journey with the country on, he looks toward the next front that comes by
## day, and a picture is taken so many minutes before it is here, and after. Needs a window (not --headless); a software render shows shape and
## colour only: NOT GPU-verified.
## godot --path game --script res://tests/we/we_front_film.gd -- out=<dir> [seed=15] [state=storm] [size=1600x900] [at=100,60,25,8,-3]

const LJ := preload("res://tests/life/life_journey.gd")

var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var o := {"out": OS.get_user_data_dir(), "seed": "15", "state": "", "size": "1600x900", "at": "100,60,25,8,-3"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(int(String(o["size"]).get_slice("x", 0)), int(String(o["size"]).get_slice("x", 1)))
	var j := await LJ.begin(self, "we_front_film", "old_empire", int(o["seed"]))
	v = j.get("v")
	if not bool(j.get("ok", false)):
		print("no journey: ", j.get("error", ""))
		quit(1)
		return
	(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	var c := {}
	for _i in 24 * 60:
		c = WeFront.coming(v.session, 6)
		var h := posmod(int(c.get("at", 0)), 1440) / 60
		if not c.is_empty() and WeFront.rank(v.session.weather_sim.weather_state) == 0 and h >= 10 and h <= 17 and (o["state"] == "" or o["state"] == String(c["state"])) \
				and int(c["at"]) - ValleyOrientation.visible_minute(v) > 100:
			break
		ValleyOrientation.pass_minutes(v, 60)
		v.apply_live_weather_to_scene()
		if _i % 12 == 0:
			await process_frame
	print("front: ", c)
	v.atmosphere_rig.clock_paused = true
	for left: String in String(o["at"]).split(","):
		v.atmosphere_rig.clock_paused = false
		ValleyOrientation.pass_minutes(v, maxi(0, int(c["at"]) - int(left) - ValleyOrientation.visible_minute(v)))
		v.apply_live_weather_to_scene()
		v.atmosphere_rig.clock_paused = true
		var a := v.player_actor
		LJ.face(v, a.global_position + (c["from"] as Vector3) * 50.0)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 9000 or v.world.is_held(a):
			await process_frame
		await RenderingServer.frame_post_draw
		var path := String(o["out"]).path_join("front_%s_%s.png" % [String(c["state"]), left.replace("-", "after")])
		root.get_texture().get_image().save_png(path)
		print(path.get_file(), " m ", snappedf(ValleyFront.of(v).m, 1.0), " ", ValleyFront.of(v).drawn())
	await LJ.finish(self, j)
	quit()
