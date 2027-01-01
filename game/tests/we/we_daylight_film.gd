extends SceneTree
## Pictures of the day's length (cloud WE, DayLight, docs/cloud/we/daylight.md), no gate: Belorgard under a clear sky in midwinter at 08:15 and 17:30 and in
## midsummer at 04:50 and 20:45. Needs a window; a software render shows shape and colour only: NOT GPU-verified.
## godot --path game --script res://tests/we/we_daylight_film.gd -- out=<dir> [size=1600x900]

const LJ := preload("res://tests/life/life_journey.gd")
const SHOTS := [["midwinter", 0.875, 8.25], ["midwinter", 0.875, 17.5], ["midsummer", 0.375, 4.83], ["midsummer", 0.375, 20.75]]

var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var o := {"out": OS.get_user_data_dir(), "size": "1600x900"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(int(String(o["size"]).get_slice("x", 0)), int(String(o["size"]).get_slice("x", 1)))
	var j := await LJ.begin(self, "we_daylight_film", "old_empire", 15)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		print("no journey: ", j.get("error", ""))
		quit(1)
		return
	var veil: Object = (j["launcher"] as Object).call(&"loading_veil")
	var until := Time.get_ticks_msec() + 45000
	while bool(veil.get(&"visible")) and Time.get_ticks_msec() < until:
		await process_frame
	if bool(veil.get(&"visible")):
		veil.call(&"show_3d", true)
	root.disable_3d = true
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	v.set_live_weather("clear")
	for shot: Array in SHOTS:
		v.atmosphere_rig.clock_paused = false
		var ws := v.session.weather_sim
		var days := roundi(fposmod(float(shot[1]) - DayLight.year_of(ws), 1.0) * 4.0 * ws.season_days)
		if days < 4 * ws.season_days - 3:
			ValleyOrientation.pass_minutes(v, days * 1440)
		ValleyOrientation.pass_minutes(v, posmod(roundi(float(shot[2]) * 60.0) - ValleyOrientation.visible_minute(v), 1440))
		v.apply_live_weather_to_scene()
		v.atmosphere_rig.clock_paused = true
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 6000:
			await process_frame
		root.disable_3d = false
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var name := "%s_%s.png" % [shot[0], DayLight.hhmm(float(shot[2])).replace(":", "")]
		root.get_texture().get_image().save_png(String(o["out"]).path_join(name))
		root.disable_3d = true
		print("shot ", name, " year ", snappedf(DayLight.today, 0.001), " sun up ", DayLight.hhmm(DayLight.rise_h()), " down ", DayLight.hhmm(DayLight.set_h()), " night ", snappedf(v.atmosphere_rig.get_night_factor(), 0.01))
	await LJ.finish(self, j)
	quit()
