extends "res://tests/qa/pt2/pt_delve2.gd"
## QA AUDIT_11, point 3: stands before every door locked with a key of one dungeon, without the key, and presses E: what does he read, and is it
## so? In by the mouth and E; then HARNESS: level by level by the game's own way (take_link), set down before the lock. --world=N --slot=N


func _run() -> void:
	slot = int(_arg("slot", "1"))
	p = QP.new(self, "lockdoor%s_%d" % [_arg("world", "1"), slot])
	if not await _new_journey("lockdoor%s_%d" % [_arg("world", "1"), slot]):
		print("LOCKDOOR no boot")
		quit(1)
		return
	var vw: ValleyWorld = p.v.world
	vw.arrival_timeout_s = 280.0
	var ent := {}
	for e: Dictionary in vw.region.design.entrances:
		if int(e["slot"]) == slot:
			ent = e
	var m: Vector2 = ent["mouth"]
	var from := m - ((ent["pos"] as Vector2) - m).normalized() * 15.0
	vw.teleport_player(p.v.player_actor, Vector3(from.x, vw.ground_y_at(from.x, from.y) + 0.4, from.y))
	var t0 := Time.get_ticks_msec()
	while vw.is_held(p.v.player_actor) and Time.get_ticks_msec() - t0 < 300000:
		await p.frames(1)
	await p.seek(Vector3(m.x, 0.0, m.y), 1.5, 60.0)
	await p.go(Vector3(m.x, 0.0, m.y), 0.8, false)
	p.look_at(Vector3((ent["pos"] as Vector2).x, 0.0, (ent["pos"] as Vector2).y))
	await p.frames(10)
	await p.key("E")
	await _descend()
	sd = vw.site_dungeons
	print("LOCKDOOR in: %s, %s" % [str(p.v._in_dungeon), sd.title(slot)])
	if not p.v._in_dungeon:
		print("LOCKDOOR not in: %.1f m from the mouth, words '%s'" % [Vector2(_me().x, _me().z).distance_to(m), p.hud_prompt()])
		quit(1)
		return
	var st := sd.state(slot)
	var plan: Dictionary = st.plan
	for lock: Dictionary in (plan.mission as Dictionary).get("locks", []):
		if String(lock.get("kind", "key")) != "key":
			continue
		for _hop in 12:                                   # down (or up) to the lock's own level
			var lv := int(sd.state(slot).level)
			if lv == int(lock.level):
				break
			var best := ""
			for id: Variant in (sd.state(slot).built.link_points as Dictionary):
				var tg := sd.link_target(slot, String(id))
				if not tg.is_empty() and absi(int(tg.level) - int(lock.level)) < absi(lv - int(lock.level)):
					best = String(id)
			if best == "":
				break
			var r := sd.take_link(slot, best)
			vw.teleport_player(p.v.player_actor, r.at)
			await p.frames(60)
		var mp: Dictionary = (sd.state(slot).built.mission_points as Dictionary).get("lock:" + String(lock.id), {})
		if mp.is_empty() or int(sd.state(slot).level) != int(lock.level):
			print("LOCKDOOR %s: not got to (level %d of %d)" % [lock.id, int(sd.state(slot).level), int(lock.level)])
			continue
		var at := sd._stand_world(slot, mp.pos)
		p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
		vw.teleport_player(p.v.player_actor, at)
		await p.frames(30)
		for q in 8:
			if p.hud_prompt().contains("lock"):
				break
			p.look_at(_me() + Vector3(sin(q * TAU / 8.0), 0, cos(q * TAU / 8.0)) * 3.0)
			await p.frames(12)
		var words := p.hud_prompt()
		var n := p.toasts.size()
		await p.key("E")
		await p.frames(40)
		print("LOCKDOOR %s on level %d, its key on level %d | '%s' -> %s" % [lock.id, int(lock.level), int(lock.key_level), words, str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text)))])
	print("LOCKDOOR errors %d %s" % [p.trap.count, str(p.trap.lines).left(600)])
	quit(0)
