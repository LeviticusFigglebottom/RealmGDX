extends SceneTree
## Belorgard's basin in the world's climates, the same views in each (HomeLand). GPU:
##   godot --path game --script res://world/region/tools/home_climates.gd -- out=<dir> [climates=temperate,frozen,cold,warm,hot,temperate:deepwood]
##       [seed=1] [views=road,fields,river] [hour=12] [quit_s=280]
## A word may name its own views: cold:birch_hills/road+river. Writes <climate>_<land>_<view>.png at 1920 x 1080, and prints how many trees, plants and houses each world has.

const Lib := preload("res://tests/saves/home_land_lib.gd")
## name -> [eye x, eye z, metres over the ground, look at x, z, metres over the ground there]
const VIEWS := {
	"road": [9.0, 10.5, 1.9, -14.0, -15.0, 3.0],
	"fields": [66.0, -4.0, 11.0, 122.0, 44.0, 1.0],
	"river": [-52.0, 44.0, 10.5, -96.0, 10.0, 2.0],
	"jetty": [-68.5, 30.0, 1.7, -90.0, 20.0, 0.5],
	"high": [96.0, 118.0, 46.0, -30.0, -20.0, 0.0],
}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var out := String(args.get("out", "user://home_climates"))
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("home_climates")
	DirAccess.make_dir_recursive_absolute(tmp)
	create_timer(String(args.get("quit_s", "280")).to_float()).timeout.connect(func() -> void:
		print("H stopped: watchdog")
		quit(3))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	for word: String in String(args.get("climates", "temperate,frozen,cold,warm,hot")).split(","):
		var only := word.get_slice("/", 1) if word.contains("/") else String(args.get("views", "road,fields,river"))
		word = word.get_slice("/", 0)
		var climate := word.get_slice(":", 0)
		var t0 := Time.get_ticks_msec()
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": int(args.get("seed", "1")), "overrides": {"world.climate": climate}} if not word.contains(":")
			else {"seed": int(args.get("seed", "1")), "overrides": {"world.climate": climate}, "home_land": word.get_slice(":", 1)})
		var w := lv.world
		load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
		lv.call("set_live_weather", "clear")
		for n: Node in root.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
		var cam := Camera3D.new()
		cam.far = 1600.0
		cam.fov = 62.0
		root.add_child(cam)
		cam.make_current()
		lv.player_actor.visible = false
		var f: Dictionary = Lib.facts(lv)
		print("H %s: land '%s', opened in %d ms, trees %s, plants %s, houses %d" % [climate, w.home_land, Time.get_ticks_msec() - t0, str(w.foliage_stats.get("trees", 0)), str(w.foliage_stats.get("undergrowth", 0)), (f["houses"] as Array).size()])
		for v: String in only.replace("+", ",").split(","):
			var q: Array = VIEWS[v]
			var ground: float = w.ground_y_at(float(q[0]), float(q[1]))
			var eye := Vector3(q[0], ground + float(q[2]), q[1])
			lv.player_actor.global_position = Vector3(q[0], ground + 0.1, q[1])
			cam.global_position = eye
			cam.look_at(Vector3(q[3], w.ground_y_at(float(q[3]), float(q[4])) + float(q[5]), q[4]), Vector3.UP)
			var snap: Dictionary = (lv.session.sync_weather_to_world(w.home_land if w.home_land != "" else String(w.biome_id), -1, true) as Dictionary).duplicate(true)
			if w.overworld.home_look() != null:
				snap = w.overworld.home_look().tint_snapshot(snap, eye)
			snap["hour"] = int(args.get("hour", "12"))
			snap["minute"] = 0
			lv.atmosphere_rig.apply_snapshot(snap, {"target_center": eye, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
			var until := Time.get_ticks_msec() + 3500
			while Time.get_ticks_msec() < until:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%s.png" % [out, climate, w.home_land if w.home_land != "" else "meadow", v])
		cam.queue_free()
		await Lib.close(self, lv)
	print("H done")
	quit(0)
