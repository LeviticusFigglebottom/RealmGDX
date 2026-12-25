extends SceneTree
## Cloud CT: what the country's towns are proud of, as he sees it from where he rides in and from five metres. A tool, no test.
## Software-rendered: llvmpipe / NOT GPU-verified; shapes, places and words only, never colour or light.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 --path game
##     --script res://tests/townlife/pride_look.gd -- --out=/dir [--seed=1] [--hour=12] [--only=0,2] [--give=goat_preacher,hog_mayor]
## --give: these prides, one a town in the order of the places, instead of their own (to look at one nobody has on this seed).

const LC := preload("res://tests/life/life_country.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var opt := {"seed": "1", "out": "user://prides", "hour": "12", "only": "", "give": ""}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(String(opt.out))
	ValleyArrival.ask_without_window = false
	var c: RefCounted = LC.new()
	if not await c.boot_seed(self, "pride_look", int(opt.seed), {}):
		quit(1)
		return
	for _i in 4000:
		await process_frame
		if c.v._ready_done:
			break
	var tl: TownLife = c.tl()
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs
	var give := String(opt.give).split(",", false)
	if not give.is_empty():
		var rec_kept := TownLifeLog.of(c.v.session).part(c.v.local_slot, TownPrides.PART)
		rec_kept.clear()
		for i in mini(give.size(), recs.size()):
			rec_kept["s%d" % int(recs[i]["settlement_id"])] = give[i]
		tl.replan()
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	for i in recs.size():
		if String(opt.only) != "" and not String(opt.only).split(",").has(str(i)):
			continue
		var rec: Dictionary = recs[i]
		var t := tl.town_of(c.v, "s%d" % int(rec["settlement_id"]))
		var s: Dictionary = (tl.handlers[TownPrides.PART] as TownPrides).spot_of(c.v, t)
		root.scaling_3d_scale = 0.25                              # small until the picture is taken: a software frame costs a second
		c.LJ.stand(c.v, Vector3(rec["pos"].x, 0.0, rec["pos"].y), Vector3(s["pos"].x, 0.0, s["pos"].y))      # set down there, not walked
		await process_frame
		await c.D.wait_ground()
		if c.v.atmosphere_rig != null:
			c.v.atmosphere_rig.set_hour(float(opt.hour), true)
		var end := Time.get_ticks_msec() + 60000                 # the ground, the houses and the crowd are built a piece a frame
		while Time.get_ticks_msec() < end:
			await process_frame
		# In software the country grows for minutes: wait until no card veils it any more, half an hour at the most.
		var patience := Time.get_ticks_msec() + 1800000
		while Time.get_ticks_msec() < patience and root.find_children("*", "CanvasLayer", true, false).any(func(l: Node) -> bool: return (l as CanvasLayer).visible and _veils(l)):
			await process_frame
		print("LOOK waited %.0f s for the cards" % ((Time.get_ticks_msec() - end + 60000) / 1000.0))
		for l2: Node in root.find_children("*", "CanvasLayer", true, false):      # nothing of the screen's words over the picture
			(l2 as CanvasLayer).visible = false
		var at: Vector2 = s["pos"]
		var front := Vector2(sin(float(s["yaw"])), cos(float(s["yaw"])))
		var edge: Vector2 = rec.get("arrival", rec["pos"])
		var id := String(t["identity"]["pride"])
		var shots := {"near": [at + front.rotated(0.45) * 5.0, 1.7], "square": [at + front.rotated(-0.3) * 15.0, 2.4], "in": [at + (edge - at).normalized() * 32.0, 2.4], "above": [at + front * 20.0, 15.0]}
		root.scaling_3d_scale = 1.0
		for n: String in shots:
			var from: Vector2 = shots[n][0]
			cam.global_position = Vector3(from.x, c.v.world.ground_y_at(from.x, from.y) + float(shots[n][1]), from.y)
			cam.look_at(Vector3(at.x, c.v.world.ground_y_at(at.x, at.y) + 1.0, at.y))
			if not RenderingServer.frame_pre_draw.is_connected(cam.make_current):
				RenderingServer.frame_pre_draw.connect(cam.make_current)      # the player's own camera takes the picture back each frame
			for _i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(String(opt.out).path_join("s%s_%s_%s.png" % [opt.seed, id, n]))
		print("LOOK %s: %s at %s, %.0f m from the middle" % [t["name"], id, at.snappedf(0.1), at.distance_to(rec["pos"])])
	quit(0)


## Is this a card that hides the world while it is laid (the launcher's or ArrivalCard's)?
static func _veils(l: Node) -> bool:
	var sc := l.get_script() as Script
	return sc != null and sc.resource_path.get_file() == "loading_veil.gd"
