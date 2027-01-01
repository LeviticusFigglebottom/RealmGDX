extends SceneTree
## Pictures of the meetings the weather makes on the road (cloud WE, docs/cloud/we/between.md), no gate: New Journey with the country on, each of
## them is set down where the rule has it stand, and a picture is taken from a man's eye some metres off. Needs a window (not --headless); a
## software render shows shape and colour only: NOT GPU-verified.
## godot --path game --script res://tests/we/we_way_film.gd -- out=<dir> [seed=5] [kinds=sky_cart,sky_fire] [size=1600x900] [m=7]

const LJ := preload("res://tests/life/life_journey.gd")
const SKY := {"sky_oak": ["rain", 11.0], "sky_storm_oak": ["storm", 13.0], "sky_cart": ["clear", 11.0], "sky_river": ["clear", 11.0], "sky_fog": ["fog", 9.0],
	"sky_fire": ["clear", 19.5], "sky_thanks": ["clear", 11.0], "sky_grudge": ["clear", 11.0]}
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var o := {"out": OS.get_user_data_dir(), "seed": "5", "size": "1600x900", "m": "7", "kinds": ",".join(PackedStringArray(SKY.keys()))}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(int(String(o["size"]).get_slice("x", 0)), int(String(o["size"]).get_slice("x", 1)))
	var j := await LJ.begin(self, "we_way_film", "old_empire", int(o["seed"]))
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
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var wm := ValleyWayMeets.of(v)
	var cam := Camera3D.new()
	cam.fov = 60.0
	root.add_child(cam)
	for kind: String in String(o["kinds"]).split(","):
		v.atmosphere_rig.clock_paused = false
		ValleyOrientation.pass_minutes(v, int(fposmod(float(SKY[kind][1]) - WildEncounters.hour_of(v), 24.0) * 60.0))
		v.set_live_weather(String(SKY[kind][0]))
		v.atmosphere_rig.clock_paused = true
		wild._clear(v, v.local_slot)
		var at := Vector3.INF
		var place := {}
		for id: String in wild.roads(v):                         # the first spot on any road where the rule has it stand
			var r: Dictionary = wild.roads(v)[id]
			var s := float(r["s0"]) + 60.0
			while s < float(r["s1"]) - 90.0 and not at.is_finite():
				var q := WildEncounters._road_xz(r, s)
				place = wild.place_info(v, Vector3(q.x, v.world.ground_y_at(q.x, q.y), q.y))
				place["s_dir"] = 1.0
				if not bool(place["in_town"]) and String(place["road"]) == id:
					if kind in ["sky_oak", "sky_storm_oak"]:              # woods grow where he is: set down first, then asked
						if fmod(s, 160.0) < 20.0:
							LJ.stand(v, place["pos"])
							for _i in 120:
								await process_frame
							at = wm._spot(v, wild, place, kind)
					else:
						at = wm._spot(v, wild, place, kind)
				s += 20.0
			if at.is_finite():
				break
		if not at.is_finite():
			print(kind, ": nowhere")
			continue
		LJ.stand(v, place["pos"])
		for _i in 200:
			await process_frame
		var hook := {"kind": kind, "source": "", "ref": "0", "facts": {"name": "Runa Cobb", "deed": ""}}
		var e := wild._make(v, kind, wild.read_world(v, place), place, hook, 1, WildEncounters.now_min(v), Vector3(at.x, v.world.ground_y_at(at.x, at.z), at.z))
		wild._live[v.local_slot] = e
		wild._build_bodies(v, e)
		var me: Vector3 = place["pos"]
		var eye: Vector3 = (e["pos"] as Vector3) + (me - (e["pos"] as Vector3)).normalized() * float(o["m"])
		eye.y = v.world.ground_y_at(eye.x, eye.z) + 1.75
		cam.global_position = eye
		cam.look_at((e["pos"] as Vector3) + Vector3(0.0, 1.1, 0.0))
		cam.current = true
		v.player_actor.visible = false
		RenderingServer.render_loop_enabled = false          # nothing is drawn while the bodies are made (a box without a GPU); on again for the picture
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 9000 or v.world.is_held(v.player_actor):
			await process_frame
		for l: Node in root.find_children("*", "CanvasLayer", true, false):      # the loading card came back when he was set down
			(l as CanvasLayer).visible = false
		RenderingServer.render_loop_enabled = true
		root.disable_3d = false
		cam.current = true
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(String(o["out"]).path_join("way_%s.png" % kind))
		root.disable_3d = true
		var by := root.get_camera_3d()
		print("  taken by %s at %s, looking %s; ours %s; bodies %s" % [by, by.global_position.snappedf(0.1), (-by.global_basis.z).snappedf(0.01), by == cam, (e["nodes"] as Array).map(func(n: Variant) -> Variant: return (n as Node).get_child_count() if is_instance_valid(n) else "gone")])
		var f := wm._fire
		if f != null:
			print("  the fire at %s, ground there %.2f, seen %s; tick %s" % [f.global_position.snappedf(0.01), v.world.ground_y_at(f.global_position.x, f.global_position.z), f.is_visible_in_tree(), e.get("state")])
			for n: Node in f.find_children("*", "", true, false):
				print("    ", n, " ", (n as Node3D).global_position.snappedf(0.01) if n is Node3D else "")
		print("%s at %s, %s %s" % [kind, (e["pos"] as Vector3).snappedf(0.1), v.session.weather_sim.surface_land(), WeatherActs.state(v)])
	await LJ.finish(self, j)
	quit()
