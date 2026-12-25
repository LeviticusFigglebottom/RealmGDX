extends SceneTree
## A gauge, not in CI (the whole valley, 3 to 6 GB): what the score does in the live valley, what the facts say, what a
## frame of it costs.   REALM_WORLD_SOUND=1 flock ... godot --headless --path game --script res://audio/world/tests/gauge_score_valley.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while (WorldSound.of(lv) == null or lv.player_actor == null) and Time.get_ticks_msec() - t0 < 400000:
		await process_frame
	var ws := WorldSound.of(lv)
	print("GAUGE mounted ", ws != null, " after ", Time.get_ticks_msec() - t0, " ms")
	if ws == null:
		quit(1)
		return
	var s := ws.layer(&"score") as ScoreVoice
	var spots := [["start", Vector3.INF]]
	var world := lv.world as Object
	if world.get(&"shrines") is Array and not (world.get(&"shrines") as Array).is_empty():
		spots.append(["shrine", (world.get(&"shrines") as Array)[0]])
	var e := FlagonDoor.of(lv).entry()
	if e.get("door") is Vector3:
		spots.append(["flagon", (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 6.0])
	var land := world.get(&"landscape") as Object
	for k in 4000:                                         # a stretch of road well outside the village
		var at := Vector2.from_angle(k * 0.7) * (110.0 + 0.03 * k)
		if (land.call(&"_query_road_info", at.x, at.y) as Vector2).x < 0.5:
			spots.append(["road", Vector3(at.x, float(lv.world.call(&"surface_height", at.x, at.y)) if lv.world.has_method(&"surface_height") else 12.0, at.y)])
			break
	spots.append(["siege", lv.player_actor.global_position + Vector3.UP * 0.2])
	for sp: Array in spots:
		if (sp[1] as Vector3).is_finite():
			lv.player_actor.global_position = (sp[1] as Vector3) + Vector3.UP * 1.5
		if sp[0] == "flagon":                              # eight in the evening: the bard is at it
			(lv.ai_director.clock as ValleyClock).set_free_running(1210.0)
		if sp[0] == "siege":
			var vs := ValleySiege.of(lv)
			print("GAUGE siege ", vs.force())
			if not vs.is_besieged():
				vs.begin(lv.session, int(lv.session.active_settlement_id), 1, 2, 1, Vector2(1, 0), true)
		var t1 := Time.get_ticks_msec()
		var cost := 0
		var worst := 0
		var n := 0
		while Time.get_ticks_msec() - t1 < 30000:
			var u := Time.get_ticks_usec()
			s.tick(0.0, ws.facts)
			u = Time.get_ticks_usec() - u
			cost += u
			worst = maxi(worst, u)
			n += 1
			await process_frame
		var f := ws.facts
		print("GAUGE ", sp[0], " facts ", f.row(), " people=", f.people, " road_m=", snappedf(f.road_m, 0.1), " holy=", snappedf(f.holy, 0.01), " news=", f.news, " sitting=", f.sitting)
		print("GAUGE ", sp[0], " score ", s.row(), " heard ", s.heard_count(), " players ", s.players.musicians.keys())
		print("GAUGE ", sp[0], " tick mean ", cost / maxi(1, n), " us, worst ", worst, " us over ", n)
	print("GAUGE log ", s.log_)
	quit(0)
