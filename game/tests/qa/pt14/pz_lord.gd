extends "res://tests/qa/pt14/pz_road.gd"
## QA, the lead's letters of 30 December: a lord's hall by keys. The mouths of this country with a lord are read; the one asked for (kind=<part of his
## name or of the site's kind>, else the shallowest) is entered by E. HARNESS: set down before the mouth and at the head of each stair, and
## `hale` keeps his health so that the fight is seen to its end. Then he walks in, fights by the sword and the guard, and it is written down: what
## he is told, each phase, how often he is hit and by what, how long, whether he is ever held, what lies there after, up again.
## list   only names them


func stand_at_(at: Vector3) -> void:
	w.teleport_player(p.v.player_actor, at)
	var t := Time.get_ticks_msec()
	await p.frames(6)
	while (w.is_held(p.v.player_actor) or SiteDescent.is_waiting(p.v)) and Time.get_ticks_msec() - t < 180000:
		await process_frame


func _run() -> void:
	what = "lord"
	var kind := ""
	var hale := Array(OS.get_cmdline_user_args()).has("hale")
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("kind="):
			kind = s.trim_prefix("kind=")
	p = PT.new(self, "pz_lord")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	w = p.v.world
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	mark = Time.get_ticks_msec()
	var best := {}
	for e: Dictionary in w.region.design.entrances:
		var s := int(e.get("slot", 0))
		if s <= 0:
			continue
		w.ensure_dungeon(s, w.roster_spec(s))
		var site: Dictionary = w.site_dungeons.site_for_slot(s)
		if site.is_empty():
			continue
		var c := DbBossBook.card(site.plan, site.near)
		if c.is_empty():
			continue
		print("[lord] mouth %d: %s (%s), %s, level %d of %d" % [s, c.name, c.id, site.plan.kind, int(c.level), (site.plan.levels as Array).size()])
		var hit := kind == "" or ("%s %s %s" % [c.name, c.id, site.plan.kind]).containsn(kind)
		if hit and (best.is_empty() or int(c.level) < int((best._card as Dictionary).level)):
			best = e.duplicate()
			best["_card"] = c
	if Array(OS.get_cmdline_user_args()).has("list") or best.is_empty():
		quit(0)
		return
	var slot := int(best.slot)
	var c2: Dictionary = best._card
	var m: Vector2 = best.mouth
	var od: Vector2 = best.get("out", (m - (best.pos as Vector2)).normalized())
	await down(ground(m + od * 6.0))
	for _t in 6:
		await p.walk_keys(Vector3(m.x, 0, m.y), 1.0, 6.0)
		p.look_at(Vector3(m.x, p.v.player_actor.global_position.y, m.y))
		await p.idle(0.5)
		await p.key("E")
		for _w in 60:
			await p.idle(0.5)
			if p.v._in_dungeon:
				break
		if p.v._in_dungeon:
			break
		await p.close_all()
	leg_("into the place of %s, below %s" % [c2.name, p.v._in_dungeon])
	var sd: ValleySiteDungeons = w.site_dungeons
	for _hop in 8:
		var st: Dictionary = sd.state(slot)
		if int(st.level) == int(c2.level):
			break
		for id: String in (st.built as Dictionary).get("link_points", {}):
			var t := sd.link_target(slot, id)
			if not t.is_empty() and int(t.level) > int(st.level) and int(t.level) <= int(c2.level):
				await stand_at_(sd._stand_world(slot, st.built.link_points[id] as Vector3i))
				await p.idle(0.5)
				await p.key("E")
				for _w in 60:
					await p.idle(0.5)
					if int(sd.state(slot).level) != int(st.level) and not SiteDescent.is_waiting(p.v) and not w.is_held(p.v.player_actor):
						break
				break
	if int(sd.state(slot).level) != int(c2.level):
		wrong("he does not come to the lord's level")
		quit(0)
		return
	var live := sd.state(slot).get("boss") as DbBossLive
	var centre: Vector3 = live._centre_world()
	leg_("on the lord's level, %.0f m from his hall's middle" % far(centre))
	await stand_at_(centre + Vector3(7.0, 0.2, 0.0))                               # HARNESS: past the lesser folk of the level, seven metres from the middle
	await p.idle(2.0)
	leg_("in the hall; he is awake %s; said %s" % [live.engaged, str(live.lines.slice(-4)).left(500)])
	var a := p.v.player_actor
	var t0 := Time.get_ticks_msec()
	var hits := 0
	var lost := 0.0
	var swings := 0
	var landed := 0
	var stuck_s := 0
	var n0 := p.toasts.size()
	var alive := true
	while Time.get_ticks_msec() - t0 < 240000 and live != null and is_instance_valid(live) and not a.is_down():
		if hale:
			a.vitals.hp = a.vitals.max_hp
		var hp0 := a.vitals.hp
		var f := p.nearest_foe(40.0)
		if f.is_empty():
			break
		var at := a.global_position
		if far(f["pos"]) > 2.6:
			await p.seek(f["pos"], 2.4, 4.0)
			stuck_s = stuck_s + 1 if a.global_position.distance_to(at) < 0.3 and far(f["pos"]) > 3.5 else 0
			if stuck_s == 8:
				wrong("he cannot come nearer than %.1f m to %s for half a minute" % [far(f["pos"]), f.get("name", f.get("id"))])
		var r: Dictionary = await p.duel("guard", 6.0, "the lord", 8.0)
		swings += int(r.get("swings", 0))
		landed += int(r.get("foe_hits", 0))
		if a.vitals.hp < hp0 - 0.5:
			hits += 1
			lost += hp0 - a.vitals.hp
		await p.close_all()
		if is_instance_valid(live) and not live.boss_rec().is_empty():
			alive = bool(live.boss_rec().get("alive"))
			if not alive:
				break
	leg_("the fight: %d s, %d swings, %d landed, he was hurt in %d rounds for %.0f; he is down %s; the lord's part %s; told %s" % [(Time.get_ticks_msec() - t0) / 1000, swings, landed, hits, lost, a.is_down(), "alive" if alive else "dead", str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(130))).left(2600)])
	var tt := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tt < 60000 and (p.v.player_actor.is_down() or w.is_held(p.v.player_actor)):
		await p.idle(0.5)
	await p.idle(3.0)
	await p.close_all()
	await can_walk("the fight")
	if p.v._in_dungeon:
		var said: String = await p.save_key()
		await p.idle(2.0)
		var at0 := p.v.player_actor.global_position
		var back: String = await load_key_()
		w = p.v.world
		await p.idle(3.0)
		if not p.v._in_dungeon or at0.distance_to(p.v.player_actor.global_position) > 2.0:
			wrong("F5 and F9 in the hall: %s / %s, %.1f m from there, below %s" % [said, back, at0.distance_to(p.v.player_actor.global_position), p.v._in_dungeon])
		await can_walk("F9 in the hall")
	leg_("in the end")
	print("[lord] WRONG %d; errors %d %s; hitches %s" % [bad, p.trap.count, str(p.trap.lines).left(1200), str(p.hitches).left(500)])
	quit(0)
