extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_8 section 10, the lead's order of 24 December, 18:00 ET: seed 7's empty market, person by person.
##   do=where   who keeps a stall by his own day, and at 08:30, 09:30, 10:30, 11:30 and 12:50: where he stands, doing what, sent by whom
##   do=ahead   the errand left open: the board read by key, the bout with Ser Aldric, the crag by keys; what the road counts
## seed=N. HARNESS: the first evening's steps are told to the road as done and the night slept; the hours passed.
const STALL := ["stall_front", "closing_stall"]


func _run() -> void:
	var what := "where"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("do="):
			what = s.trim_prefix("do=")
	p = PT.new(self, "keep_" + what)
	if not await p.boot_clicks("", 7):
		quit(1)
		return
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 20000:
		await p.idle(0.2)
	await p.key("ENTER")
	await p.idle(1.0)
	var ori := ValleyOrientation.of(p.v)
	for c: String in ["at_flagon", "welcomed", "met_marta", "inside"]:
		ori._event(c)
	for _k in 3:
		ValleyOrientation.sleep_until_morning(p.v)
		await p.idle(1.0)
		if p.v.atmosphere_rig.get_hour() > 5.5 and p.v.atmosphere_rig.get_hour() < 12.0:
			break
	ori._event("rested")
	await p.idle(1.0)
	await p.close_all()
	print("[keep] %s, step '%s'" % [p.clock_str(), step()])
	if what == "where":
		await where()
	else:
		await ahead()
	print("[keep] errors %d %s" % [p.trap.count, str(p.trap.lines).left(600)])
	quit(0)


func where() -> void:
	var res: ValleyResidents = p.v.deeds_presenter._residents()
	var tb := res.table
	print("[keep] the town feels %s; a market day: %s" % [str(tb.current_town_reasons()), str([tb.at("harl", 600, true) != tb.at("harl", 600, false)])])
	for h: Array in [[8, 30], [9, 30], [10, 30], [11, 30], [12, 50]]:
		var want: int = h[0] * 60 + h[1]
		var now := int(p.v.atmosphere_rig.get_hour() * 60.0)
		ValleyOrientation.pass_minutes(p.v, maxi(0, want - now - 8))
		var t := Time.get_ticks_msec()
		while int(p.v.atmosphere_rig.get_hour() * 60.0) < want and Time.get_ticks_msec() - t < 30000:
			await p.idle(0.3)
		var m := int(p.v.atmosphere_rig.get_hour() * 60.0)
		print("[keep] == %s, the goal line '%s'" % [p.clock_str(), p.goal()])
		for person: Dictionary in tb.people:
			var own := tb.at(String(person.row_key), m, false, int(person.shift_min))
			if not String(own.get("activity", "")) in STALL:
				continue
			var plan := tb.at_person(person, m)
			var a: Variant = res.agent(String(person.key))
			print("[keep]    %s (%s): his own day says %s; the plan %s in %s, from '%s' | in the world: %s, %s, phase %s at %s" % [person.name, person.role, own.activity, plan.activity, plan.zone, plan.source,
				a.activity if a != null else "NOBODY", a.zone if a != null else "", str(a.phase) if a != null else "", str(a.pos.snappedf(1.0)) if a != null else ""])


func ahead() -> void:
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(b.x, 0, b.z), 1.6)
	await p.key("E")
	await p.idle(1.0)
	await p.close_all()
	await p.idle(1.0)
	print("[keep] %s the board read; goal '%s', card %s" % [p.clock_str(), p.goal(), card()])
	var line := ori_line()
	for _k in 6:
		var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
		await p.go(al.get("pos", Vector3(35.5, 0, 16)), 1.8)
		if p.hud_prompt().containsn("spar"):
			break
		await wait_key(float(p.v.atmosphere_rig.get_hour()) + 0.5)
	print("[keep] %s at Ser Aldric: '%s'" % [p.clock_str(), p.hud_prompt()])
	await p.key("E")
	await p.idle(1.0)
	print("[keep] he says: %s" % fire().left(500))
	await p.close_all()
	await p.duel("guard", 40.0, "Ser Aldric (start)", 14.0)
	await p.idle(2.0)
	print("[keep] after the bout: step '%s'; guard %d parry %d counted for the yard; card %s" % [step(), line.count(0, "yard", "guard"), line.count(0, "yard", "parry"), card()])
	var c: Vector3 = p.v.world.watchtower_pos
	await p.go(Vector3(c.x, 0, c.z), 6.0)
	for _k in 3:
		await p.duel("guard", 90.0, "the crag (start)", 45.0)
		if p.v.player_actor.is_down():
			await p.idle(12.0)
			await p.close_all()
	await p.idle(2.0)
	print("[keep] %s the crag: step '%s', goal '%s', compass %s, health %.0f, down %s, crag counted %d; card %s" % [p.clock_str(), step(), p.goal(), str(goal_at()), p.v.player_actor.hp, p.v.player_actor.is_down(), line.count(0, "road", "crag_clear"), card()])


func ori_line() -> OrientationLine:
	return ValleyOrientation.of(p.v).line()
