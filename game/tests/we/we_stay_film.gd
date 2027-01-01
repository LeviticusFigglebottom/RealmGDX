extends SceneTree
## Pictures of those who have a spot and a beast of the wild (cloud WE, docs/cloud/we/fear.md), no gate: a scene beside the road, a place's person,
## who works at a place; before, startled, running, and back at the work. Needs a window (not --headless); a software render shows shape and colour only: NOT GPU-verified.
## godot --path game --script res://tests/we/we_stay_film.gd -- out=<dir> [seed=5] [hour=10] [what=scene|person|worker] [size=960x540]

const LJ := preload("res://tests/life/life_journey.gd")
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var o := {"out": OS.get_user_data_dir(), "seed": "5", "hour": "10", "what": "scene", "size": "960x540"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(int(String(o["size"]).get_slice("x", 0)), int(String(o["size"]).get_slice("x", 1)))
	var j := await LJ.begin(self, "we_stay_film", "old_empire", int(o["seed"]))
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
	await _wait(30)
	var w := ValleyLife.of(v).provider(WaysideLife.PROVIDER) as WaysideLife
	var view: PoiPeopleView = v.ai_director.poi_people
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var fr: StayingFright = null
	var id := ""
	var at := Vector3.INF
	match String(o["what"]):
		"scene":
			fr = w.fright
			for sc: Dictionary in w.scenes_now(v):
				if int(sc["people"]) >= 2 and String(sc["kind"]) != "hanging" and float(WildEncounters.town_at(v, w._ground_v3(v, sc["pos"]))["town_m"]) > 60.0:
					id = String(sc["id"])
					at = w._ground_v3(v, sc["pos"])
					break
		"person":
			fr = view.fright
			for st: Dictionary in view._sites:
				if BeastFear.answer(String(st["poi"].get("hook_detail", ""))) != BeastFear.STAND:
					id = String(st["id"])
					at = LJ.ground(v, Vector3((st["poi"]["hook_pos"] as Vector2).x, 0.0, (st["poi"]["hook_pos"] as Vector2).y))
					break
		"worker":
			fr = pl.bodies.fright
			for k: String in pl.bodies.rows:
				if not (PoiBody.row(String(pl.bodies.rows[k]["kind"])).get("people", []) as Array).is_empty() and pl.nest_by_id(k).is_empty():
					id = k
					at = pl.bodies.rows[k]["pos"]
					break
	if id == "":
		print("nobody")
		quit(1)
		return
	LJ.stand(v, LJ.ground(v, at + Vector3(0.0, 0.0, 22.0)), at)
	await _wait(60)
	while v.world.is_held(v.player_actor):
		await process_frame
	for _i in 2400:
		await physics_frame
		if String(o["what"]) == "scene" and w._bodies.has(id) and not (w._bodies[id]["rigs"] as Array).is_empty() and _i > 300 \
				or String(o["what"]) == "person" and view._people.has(id) and view._people[id].get("rig") != null and _i > 300 \
				or String(o["what"]) == "worker" and not pl.bodies.people_of(id).is_empty() and pl.bodies._people.rig_of(String(pl.bodies.people_of(id)[0])) != null and _i > 300:
			break
	if String(o["what"]) == "worker":
		if pl.bodies.people_of(id).is_empty():
			print("nobody at ", id)
			quit(1)
			return
		id = String(pl.bodies.people_of(id)[0])
		at = pl.bodies._people._people[id]["pos"]
	await _shot(cam, at, at, "before", o)
	var b: WildBestiary = null
	for i in 16:
		var q := LJ.ground(v, at + Vector3(9.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 16.0))
		if b == null and v.world.is_walkable(q) and BeastFear._seen(v, at, q):
			b = v.world.wild_monsters.raise_at("wolf", 1, q, 8800 + i * 3)
	if b != null and not b.occupants.is_empty():
		b.occupants[0].awake = true
	print("%s, wolf %s" % [id, b != null])
	for shot: Array in [["startled", 32], ["runs", 75], ["away", 420]]:
		await _wait(int(shot[1]))
		await _shot(cam, fr.at(id, 0).get("pos", at), at, shot[0], o)
		print("%s: '%s' %s" % [shot[0], fr.phase(id), fr.at(id, 0)])
	v.world.wild_monsters.send_away(b)
	for _i in 60 * 50:
		await physics_frame
		if fr.phase(id) == "back" and _i % 60 == 0 and not _seen_back:
			_seen_back = true
			await _wait(90)
			await _shot(cam, fr.at(id, 0).get("pos", at), at, "walks_back", o)
		if fr.phase(id) == "":
			break
	await _wait(60)
	await _shot(cam, at, at, "after", o)
	print("after: '%s'" % fr.phase(id))
	await LJ.finish(self, j)
	quit()


var _seen_back := false


func _shot(cam: Camera3D, p: Vector3, _home: Vector3, name: String, o: Dictionary) -> void:
	var eye := p + Vector3(5.5, 0.0, 3.0)
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.6]:
		eye = p + Vector3(5.5, 0.0, 3.0).rotated(Vector3.UP, turn)
		eye.y = v.world.ground_y_at(eye.x, eye.z) + 1.9
		if v.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p + Vector3(0.0, 1.2, 0.0), 1)).is_empty():
			break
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
	root.get_texture().get_image().save_png(String(o["out"]).path_join("stay_%s_%s.png" % [o["what"], name]))
	RenderingServer.render_loop_enabled = false
	paused = false


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame
