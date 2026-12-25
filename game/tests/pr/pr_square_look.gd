extends SceneTree
## Cloud PR: the square of a world as he first sees it, from the same spots in every world, for laying six side by side. A tool,
## no test. Software-rendered: llvmpipe / NOT GPU-verified; shapes, places and words only, never colour or light.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 --path game
##     --script res://tests/pr/pr_square_look.gd -- --preset=dark_age --out=/dir [--seed=2] [--hour=12] [--spots=arrival,square]
## Without --seed the world's own first seed (FirstSeeds). --at=x,z,yaw_deg,height adds a spot of one's own. --bare=1 leaves the world's own things out.

const Drive := preload("res://tests/townlife/town_drive.gd")
const SPOTS := {"arrival": [], "square": [Vector2(-6, 14), Vector2(1, -8), 2.4], "north": [Vector2(3, -13), Vector2(-3, 6), 2.4], "road": [Vector2(2, 34), Vector2(0, 8), 2.2], "above": [Vector2(4, 34), Vector2(0, -6), 17.0]}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var opt := {"preset": "old_empire", "seed": "", "out": "user://square", "hour": "12", "spots": "arrival,square,north,above", "at": "", "bare": ""}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(String(opt.out))
	if String(opt.bare) != "":              # the square as it was before it had anything of its world's
		TownSights.doc()["kits"] = []
	ValleyArrival.ask_without_window = false
	var d := Drive.new(self, "square_look")
	var sd := int(opt.seed) if String(opt.seed) != "" else maxi(1, FirstSeeds.seed_for(String(opt.preset)))
	var info := await d.boot("sandbox", sd, {"preset": String(opt.preset)})
	if not bool(info.get("ok", false)):
		print("LOOK no journey ", info)
		quit(1)
		return
	var v := d.v
	for _i in 4000:
		await process_frame
		if v._ready_done:
			break
	ValleyOrientation.of(v).choose("skip")
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(float(opt.hour), true)
	var end := Time.get_ticks_msec() + 25000                     # the crowd is built a body a frame
	while Time.get_ticks_msec() < end:
		await process_frame
	print("LOOK he stands at %s, world %s seed %d" % [v.player_actor.global_position.snappedf(0.1), opt.preset, sd])
	var spots := SPOTS.duplicate()
	var names := String(opt.spots).split(",", false)
	if String(opt.at) != "":
		var n := String(opt.at).split_floats(",")
		spots["own"] = [Vector2(n[0], n[1]), Vector2(n[0], n[1]) + Vector2(sin(deg_to_rad(n[2])), cos(deg_to_rad(n[2]))) * 10.0, n[3]]
		names.append("own")
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	for s: String in names:
		if s != "arrival":
			var r: Array = spots[s]
			var from: Vector2 = r[0]
			var to: Vector2 = r[1]
			cam.global_position = Vector3(from.x, v.world.ground_y_at(from.x, from.y) + float(r[2]), from.y)
			cam.look_at(Vector3(to.x, v.world.ground_y_at(to.x, to.y) + 1.4, to.y))
			if not RenderingServer.frame_pre_draw.is_connected(cam.make_current):
				RenderingServer.frame_pre_draw.connect(cam.make_current)      # the player's own camera takes the picture back each frame
		for _i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(String(opt.out).path_join("%s_%s.png" % [opt.preset, s]))
		print("LOOK %s_%s" % [opt.preset, s])
	quit(0)
