extends RefCounted
## P1 perf: going into a site dungeon and taking its stair in the real game, frame by frame (town_stress.gd shots=1 runs
## it at its end). `t` is the running tool (its _seconds, _save), `lv` the valley. Three passes, each a mouth, a stair down and the same stair up:
##   cold     nothing prefetched, the key pressed at once: the hold and its card (SiteDescent);
##   warm     the level assembled while the player stood by: no card, one short step;
##   pictures the cold way again, photographed (the pictures stall frames, so they are not measured).
## Prints DESCENT lines: how long the key took to bring the player in, the longest frame, frames over 33 and 100 ms, the
## assembly steps [count, total ms, worst ms].


static func run(t: SceneTree, lv: Node, world: ValleyWorld, rider: RigActor) -> void:
	var rg := world.region
	var pick := {}
	for e: Dictionary in rg.design.entrances:
		if not world.prefetch_site_dungeon(int(e["slot"])):
			continue
		var plan: Dictionary = world.site_dungeons.site_for_slot(int(e["slot"])).get("plan", {})
		if pick.is_empty() or (plan.get("levels", []) as Array).size() > int(pick["levels"]):
			pick = {"e": e, "levels": (plan.get("levels", []) as Array).size()}
	if pick.is_empty():
		print("DESCENT no site dungeon in this region")
		return
	var sd := world.site_dungeons
	var e2: Dictionary = pick["e"]
	var slot := int(e2["slot"])
	var m: Vector2 = e2["mouth"]
	print("DESCENT %s (%s), slot %d, %d levels" % [e2["id"], e2["poi"], slot, int(pick["levels"])])
	for pass_name: String in ["cold", "warm", "pictures"]:
		world.teleport_player(rider, Vector3(m.x, world.ground_y_at(m.x, m.y) + 0.4, m.y))
		await t.call("_until", func() -> bool: return rg.collision_live(m.x, m.y) and not world.is_held(rider), 60.0)
		await t.call("_seconds", 1.5)
		await _go(t, lv, world, sd, slot, 0, "mouth", pass_name, func() -> void: SettlementEntrances.of(lv).enter(e2))
		var link := ""
		for id: Variant in ((sd.state(slot).get("built", {}) as Dictionary).get("link_points", {}) as Dictionary).keys():
			if not sd.link_target(slot, String(id)).is_empty():
				link = String(id)
				break
		if link != "":
			world.teleport_player(rider, sd._stand_world(slot, (sd.state(slot).built as Dictionary).link_points[link] as Vector3i))
			await t.call("_seconds", 1.0)
			await _go(t, lv, world, sd, slot, int(sd.link_target(slot, link).level), "stair", pass_name, func() -> void: lv.call("site_dungeon_interact"))
			await _back_up(t, lv, world, rider, sd, slot, pass_name)
		lv.call("action_toggle_dungeon")
		sd.unmount(slot)


## The same stair again, up: from the point of the level below that leads back to a level above it.
static func _back_up(t: SceneTree, lv: Node, world: ValleyWorld, rider: RigActor, sd: ValleySiteDungeons, slot: int, pass_name: String) -> void:
	var here := int(sd.state(slot).get("level", -1))
	var points: Dictionary = (sd.state(slot).built as Dictionary).get("link_points", {})
	for id: Variant in points.keys():
		var to: Dictionary = sd.link_target(slot, String(id))
		if to.is_empty() or int(to.level) >= here:
			continue
		world.teleport_player(rider, sd._stand_world(slot, points[id] as Vector3i))
		await t.call("_seconds", 1.0)
		await _go(t, lv, world, sd, slot, int(to.level), "stair_up", pass_name, func() -> void: lv.call("site_dungeon_interact"))
		return
	print("DESCENT %s stair_up: no way back up from level %d" % [pass_name, here])


static func _go(t: SceneTree, lv: Node, world: ValleyWorld, sd: ValleySiteDungeons, slot: int, level: int, what: String, pass_name: String, key: Callable) -> void:
	if pass_name == "warm":
		sd.prefetch(slot, level)
		await t.call("_until", func() -> bool: return sd.is_ready(slot, level), 30.0)
		await t.call("_seconds", 0.5)
	else:
		sd._drain(slot)
	sd.step_ms.clear()
	LoadTrace.reset()
	RenderingServer.viewport_set_measure_render_time(t.root.get_viewport_rid(), true)
	var t0 := Time.get_ticks_usec()
	key.call()
	var call_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var held := SiteDescent.is_waiting(lv)
	var arrived := 0.0
	var worst := 0.0
	var over33 := 0
	var over100 := 0
	var shot := pass_name != "pictures"
	var prev := t0
	var n := 0
	var comp := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
	var steps := {}                          # what the frame that just ended assembled, by step
	var frames: Array = []                   # every frame over 33 ms, taken apart
	var vr := t.root.get_viewport_rid()
	while n < 90:
		await t.process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - prev) / 1000.0
		prev = now
		worst = maxf(worst, dt)
		over33 += 1 if dt > 33.3 else 0
		var c2 := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
		if dt > 33.3:
			var did: Array = []
			for k: String in sd.step_ms:
				var was: Array = steps.get(k, [0, 0.0])
				if int(sd.step_ms[k][0]) > int(was[0]):
					did.append("%s x%d %.0f ms" % [k, int(sd.step_ms[k][0]) - int(was[0]), float(sd.step_ms[k][1]) - float(was[1])])
			frames.append("%.0f ms (at %.0f ms, waiting %s): steps %s; scripts %.0f ms, physics %.0f ms, renderer's setup %.0f ms, drawing calls %.0f ms, GPU %.0f ms, pipelines compiled %d" % [dt, (now - t0) / 1000.0,
				SiteDescent.is_waiting(lv), str(did), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_cpu(vr), RenderingServer.viewport_get_measured_render_time_gpu(vr), c2 - comp])
		comp = c2
		steps = {}
		for k2: String in sd.step_ms:
			steps[k2] = [sd.step_ms[k2][0], sd.step_ms[k2][1]]
		over100 += 1 if dt > 100.0 else 0
		if SiteDescent.is_waiting(lv):
			if not shot and now - t0 > 450000:
				shot = true
				await t.call("_save", "descent_%s_card" % what)
			continue
		if n == 0:
			arrived = (now - t0) / 1000.0
		n += 1
	if pass_name == "pictures":
		await t.call("_seconds", 1.0)
		await t.call("_save", "descent_%s_arrived" % what)
		return
	print("DESCENT %s %s: call %.1f ms, card or hold %s, in after %.0f ms, worst frame %.1f ms, over 33 ms %d, over 100 ms %d, steps %s" % [pass_name, what, call_ms,
		held, arrived, worst, over33, over100, str(sd.step_ms)])
	var sp := LoadTrace.snapshot()
	print("DESCENT     the way in by its parts, ms: %s" % str(sp.keys().filter(func(k3: String) -> bool: return k3.begins_with("enter.")).map(func(k4: String) -> String: return "%s %.0f" % [k4.trim_prefix("enter."), sp[k4]])))
	for fr: String in frames:
		print("DESCENT     frame %s" % fr)
