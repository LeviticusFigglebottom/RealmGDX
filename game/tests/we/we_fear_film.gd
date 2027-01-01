extends SceneTree
## Pictures of the road's people and a beast of the wild (cloud WE, docs/cloud/we/fear.md), no gate: the walkers startled, the walkers running, a
## watch that stands. Needs a window (not --headless); a software render shows shape and colour only: NOT GPU-verified.
## godot --path game --script res://tests/we/we_fear_film.gd -- out=<dir> [seed=5] [hour=10] [armed=0] [size=960x540]

const LJ := preload("res://tests/life/life_journey.gd")
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var o := {"out": OS.get_user_data_dir(), "seed": "5", "hour": "10", "armed": "0", "size": "960x540"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(int(String(o["size"]).get_slice("x", 0)), int(String(o["size"]).get_slice("x", 1)))
	var j := await LJ.begin(self, "we_fear_film", "old_empire", int(o["seed"]))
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
	RenderingServer.render_loop_enabled = false              # a box without a GPU: drawn only for the pictures (needs no GPU particles in them)
	ValleyOrientation.pass_minutes(v, int(fposmod(float(o["hour"]) - WildEncounters.hour_of(v), 24.0) * 60.0))
	v.set_live_weather("clear")
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	await _wait(30)
	var q := {}
	for r: Dictionary in rl.parties_near(v, Vector3.ZERO, 1500.0):
		if (BeastFear.answer(String(r["role"])) == BeastFear.STAND) != (o["armed"] == "1") or bool(r["rides"]) or String(r["state"]) not in ["moving", "camp"] or float(WildEncounters.town_at(v, r["pos"])["town_m"]) < 60.0:
			continue
		LJ.stand(v, (r["pos"] as Vector3) + Vector3(0.0, 0.0, 14.0), r["pos"])
		await _wait(120)
		while v.world.is_held(v.player_actor):
			await process_frame
		q = rl.party(String(r["sid"]))
		if not q.is_empty() and rl.view.has_body(String(r["sid"])):
			break
		await _wait(400)
		q = rl.party(String(r["sid"]))
		if not q.is_empty() and rl.view.has_body(String(r["sid"])):
			break
		q = {}
	if q.is_empty():
		print("nobody")
		quit(1)
		return
	var sid := String(q["sid"])
	var at: Vector3 = q["pos"]
	var side := Vector3(cos(float(q["yaw"])), 0.0, -sin(float(q["yaw"])))
	var b: WildBestiary = null
	for m: float in [9.0, 7.5, 10.5, 12.0]:
		b = v.world.wild_monsters.raise_at("wolf", 1, LJ.ground(v, at + side * m), 8800 + int(m * 2.0)) if b == null else b
	if b != null:
		b.occupants[0].awake = true
	print("%s, %d people, wolf %s" % [q["kind"], q["people"], b != null])
	for shot: Array in [["startled", 32], ["after", 100], ["later", 120]]:
		for _i in int(shot[1]):
			await physics_frame
		q = rl.party(sid)
		if q.is_empty():
			print("gone")
			break
		var p := rl.view.body_pos(sid)
		if not p.is_finite():
			p = q["pos"]
		var eye := p - side * 5.5 + Vector3(0.0, 0.0, 1.5)
		eye.y = v.world.ground_y_at(eye.x, eye.z) + 1.9
		cam.global_position = eye
		cam.look_at(p + Vector3(0.0, 0.9, 0.0))
		cam.make_current()
		v.player_actor.visible = false
		for l: Node in root.find_children("*", "CanvasLayer", true, false):
			(l as CanvasLayer).visible = false
		paused = true                                        # the moment stands still while it is drawn
		RenderingServer.render_loop_enabled = true
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(String(o["out"]).path_join("fear_%s_%s.png" % [o["armed"], shot[0]]))
		RenderingServer.render_loop_enabled = false
		paused = false
		print("%s: %s, camera ours %s, wolf %.1f m off" % [shot[0], q["state"], root.get_camera_3d() == cam, b.nearest_m(p) if b != null else -1.0])
	await LJ.finish(self, j)
	quit()


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame
