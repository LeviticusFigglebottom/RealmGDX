extends "res://tests/wild/test_wild_scenic_stand.gd"
## Cloud Y (T, 25 December: with the open country on nobody met the elders of the towns any more): New Journey by clicks, REALM_REGION=1.
## He is set down at the edge of a town of the country, and that is written; the rest by keys.
##   CE1  coming into a town he is told who to ask for, once; at home and on the road nobody is
##   CE2  the elder stands there, of the town's own trade and culture; the key speaks to them, the card has the town's name and words
##   CE3  a trouble has two answers at least; one is given, it costs or takes what it says, and the town remembers him
##   CE4  another town has another elder
##   CE5  F5 and F9: it is remembered; CE6 no SCRIPT ERROR; planted: on the road between the towns there is nobody to speak to
## Env: Y_COUNTRY_SEED (5). Run: godot --headless --path game --script res://tests/wild/test_country_elders.gd


func _run() -> void:
	var p := QP.new(self, "y_elders")
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5)
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("CE0", false, "New Journey boots with the country on")
		_end(p)
		return
	var vv := ValleyLife.of(v).provider("villages") as ValleyVillages
	await p.frames(40)
	var at_home := ValleyVillages.entry(v).is_empty()
	var ts := WildEncounters.towns(v).filter(func(t: Dictionary) -> bool: return int(t.get("settlement_id", 0)) not in [0, AwayTown.home_of(v.session)])
	var seen: Array[String] = []
	var kinds: Array[String] = []
	for t: Dictionary in ts.slice(0, 2):
		var mid: Vector2 = t["pos"]
		var edge := mid + Vector2(0.0, float(t["radius_m"]) + 80.0)
		var toasts0: int = p.toasts.size()
		LJ.stand(v, Vector3(edge.x, v.world.ground_y_at(edge.x, edge.y), edge.y), Vector3(mid.x, 0.0, mid.y))
		await p.frames(60)
		var outside := ValleyVillages.entry(v).is_empty() and vv.interact_candidates(v, v.player_actor.global_position, Vector3.FORWARD).is_empty()
		var near := mid + Vector2(0.0, 14.0)
		LJ.stand(v, Vector3(near.x, v.world.ground_y_at(near.x, near.y), near.y), Vector3(mid.x, 0.0, mid.y))
		for i in 1500:
			if v.world.ground_live_at(mid.x, mid.y) and v.world.ground_live_at(near.x, near.y) and vv.post_pos(v).is_finite():
				break
			await p.frames(1)
		var hour := ValleyPlaces.hour(v)
		if hour < 7.0 or hour > 17.0:
			v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"get_tick")) + posmod(9 * 60 - posmod(int(ValleyPlaces._tick(v)), 1440), 1440))
		await p.frames(90)
		var who := String(ValleyVillages.elder(v).get("name", ""))
		var told := false
		# ValleyFirstHour's rules are not to be bent: no notice brings a new name in the first hour played (nobody walks this
		# far in it; he is set down here), and an arrival has one notice in its forty-five minutes. So he comes after that
		# hour, and the line has the arrival's time and a little more to come in.
		var fh := v.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
		var early := false
		if fh.played_min() < 60:
			await p.frames(120)
			for i in range(toasts0, p.toasts.size()):
				early = early or (who != "" and String((p.toasts[i] as Dictionary).get("text", "")).contains(who))
			ValleyOrientation.pass_minutes(v, 61 - fh.played_min())
		var from_min := fh.now_min()
		for f in 6000:
			for i in range(toasts0, p.toasts.size()):
				told = told or (who != "" and String((p.toasts[i] as Dictionary).get("text", "")).contains(who))
			if told or fh.now_min() - from_min > 60:
				break
			if f % 300 == 299:
				ValleyOrientation.pass_minutes(v, 5)
			await p.frames(1)
		told = told and not early
		_gate("CE1 " + str(t["settlement_id"]), at_home and outside and told, "coming in he is told who to ask for, once his first hour is over; not at home, not on the road", "'%s', outside %s, home %s, %d toasts, %d minutes" % [who, outside, at_home, p.toasts.size() - toasts0, fh.now_min() - from_min])
		var post := vv.post_pos(v)
		var left: float = await p.walk_keys(post, 1.6, 25.0, true)
		p.look_at(post)
		await p.frames(30)
		var prompt: String = p.hud_prompt()
		await p.key("E")
		await p.frames(8)
		var body: String = p.card_text()
		var town := String(v.session.settlement_name(int(t["settlement_id"])))
		_gate("CE2 " + town, left < 3.0 and prompt.contains(who) and vv.card_open() and body.length() > 20 and not body.contains("{"), "the elder of %s is spoken to by keys" % town, "%.1f m, '%s' | %s | %s" % [left, prompt, ValleyVillages._where(v), body.left(200)])
		seen.append(who)
		kinds.append(String(ValleyVillages._where(v).get("kind", "")))
		await p.press_card("ask:trouble")
		await p.frames(6)
		var tr := ValleyVillages.trouble_of(v, v.local_slot)
		var ok := false
		var said := ""
		for c: Dictionary in tr.get("choices", []):
			if vv.why_not(v.session, v.local_slot, c) != "":
				continue
			await p.press_card("do:%s:%s" % [tr["id"], c["id"]])
			await p.frames(8)
			said = String(vv.last_outcome.get("said", ""))
			ok = String(vv.last_outcome.get("choice", "")) == String(c["id"]) and int(VillagesLog.of(v.session).town(v.local_slot, int(t["settlement_id"]))["regard"]) != 0
			break
		_gate("CE3 " + town, (tr.get("choices", []) as Array).size() >= 2 and ok and said != "" and not said.contains("{"), "their trouble is answered, and the town remembers", "%s: %s" % [tr.get("id", ""), said])
		await p.close_all()
	_gate("CE4", seen.size() == 2 and seen[0] != seen[1], "another town, another elder", "%s %s" % [seen, kinds])
	var sid := int(ts[0]["settlement_id"])
	var kept := str(VillagesLog.of(v.session).town(v.local_slot, sid))
	await p.key("F5")
	await p.frames(20)
	await p.key("F9")
	await p.frames(80)
	_gate("CE5", str(VillagesLog.of(v.session).town(v.local_slot, sid)) == kept, "after a load the town still knows him", kept)
	_gate("CE6", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 4)))
	_end(p)
