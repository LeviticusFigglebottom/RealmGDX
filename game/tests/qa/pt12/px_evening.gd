extends "res://tests/qa/pt10/pu_base.gd"
## QA AUDIT_11, point 2: evenings in one village's inn, as a guest who means to stay. At hour=N he leaves the square (HARNESS: the clock is
## set), goes by the roads to settlement idx=N and in at the inn's door by E; sits down, presses every row of the table once in the order it
## stands, and again those that come new; reads all of it; gets up, speaks with who sits there; sleeps; the morning; and the next evenings
## at the same table (nights=N): what is new, what is said again word for word. seed=N
var idx := 1
var hour0 := 16.5
var nights := 2
var tap := {}
var tl: TownLife
var said_before := {}
var word_for_word := 0
var news := 0


func out(t: String) -> void:
	print("[eve] %s | %s | hp %d purse %d | %s" % [p.clock_str(), p.place(), roundi(p.v.player_actor.hp), p.purse(), t])


func hour() -> float:
	return float(p.v.atmosphere_rig.get_hour())


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("idx="):
			idx = int(s.trim_prefix("idx="))
		elif s.begins_with("hour="):
			hour0 = float(s.trim_prefix("hour="))
		elif s.begins_with("nights="):
			nights = int(s.trim_prefix("nights="))
	p = PT.new(self, "evening%d" % idx)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(hour0 - hour(), 24.0) * 60.0))      # HARNESS
	await p.idle(3.0)
	await p.close_all()
	var pl := RegionPlaces.by_idx(p.v.world.hamlet_places, idx)
	var c := Vector3((pl["pos"] as Vector2).x, 0, (pl["pos"] as Vector2).y)
	out("sets out for %s: %s" % [str(pl.get("name", idx)), " | ".join(on_screen()).left(400)])
	var left := await travel(c, 8.0, 900.0)
	out("arrives, %.0f m short: %s" % [left, " | ".join(on_screen()).left(500)])
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	for b: Dictionary in tl.businesses(p.v):
		if String(b["kind"]) in ["inn", "tavern", "alehouse"] and (b["pos"] as Vector3).distance_to(c) < float(pl["radius_m"]) + 60.0:
			print("[eve] a house: %s (%s, %s) %s" % [b["name"], b["kind"], b["keeper"], "open" if tl.is_open_now(p.v, b) else "SHUT"])
			if tap.is_empty() or String(b["kind"]) == "inn":
				tap = b
	if tap.is_empty():
		out("NO INN")
		quit(0)
		return
	for n in nights:
		out("======== EVENING %d" % (n + 1))
		await evening(n)
		await bed()
		if n + 1 < nights:
			await day_between()
	var said: String = await p.save_key()
	print("[eve] saves: %s" % said)
	print("[eve] sentences at the tables: %d new, %d word for word again" % [news, word_for_word])
	print("[eve] stops %s" % JSON.stringify(way_stops).left(2500))
	print("[eve] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	print("[eve] DONE")
	quit(0)


## Before the door; the words he gets there as he turns round.
func to_door() -> void:
	await travel(tap["pos"], 1.6, 150.0)
	for q in 12:
		if p.hud_prompt().contains(String(tap["name"])):
			break
		p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 12.0), 0, cos(q * TAU / 12.0)) * 3.0)
		await p.idle(0.2)
	out("at the door: '%s'" % p.hud_prompt())


func rows() -> Array:
	return (tl.last_card.get("choices", []) as Array).map(func(c: Dictionary) -> String: return "%s%s '%s' (%s)" % ["" if bool(c.get("enabled", true)) else "GREY ", c["id"], c["text"], c.get("hint", "")])


func evening(n: int) -> void:
	await to_door()
	await p.key("E")
	await p.idle(1.2)
	out("E: %s\n[eve]    rows %s" % [p.card_text(), "\n[eve]      ".join(rows())])
	if not p.card_ids().has("evening:sit"):
		if hour() < 18.0 or hour() > 12.0:
			await p.close_all()
			for _i in 4:
				if hour() >= 18.0:
					break
				await p.key("N")
				await p.idle(0.8)
				await p.press_card("wait_hour")
				await p.idle(1.5)
				await p.close_all()
			await to_door()
			await p.key("E")
			await p.idle(1.2)
			out("later, E: rows %s" % str(rows()))
	if not p.card_ids().has("evening:sit"):
		out("NO TABLE HERE")
		await p.close_all()
		return
	await p.press_card("evening:sit")
	await p.idle(4.0)
	var pc := p.v.player_actor
	var ev: Variant = tl.handlers["evening"]
	out("SITS (%s), %.2f m over the inn's floor; the page: %s\n[eve]    rows %s" % [str(pc.on_seat()), pc.global_position.y - float((ev.room as Dictionary).get("floor", pc.global_position.y)), p.card_text(), "\n[eve]      ".join(rows())])
	print("[eve] in the room: %s" % str((ev.seated as Dictionary).values().map(func(s: Dictionary) -> String: return "%s %s %.1f m" % [s["name"], "sits" if s["sit"] else "stands", pc.global_position.distance_to(s["pos"])])))
	var pressed := {}
	var t0 := p.tick()
	for _k in 40:
		if tl.last_card.is_empty() or p.card_ids().is_empty():
			break
		var pick := ""
		for ch: Dictionary in tl.last_card.get("choices", []):
			var id := String(ch["id"])
			if not bool(ch.get("enabled", true)) or not id.begins_with("evening:") or ["evening:bed", "evening:sit", "evening:back", "evening:leave"].has(id):
				continue
			var most := 4 if id in ["evening:hear", "evening:road"] else (6 if id in ["evening:throw", "evening:hold"] else 1)
			if int(pressed.get(id, 0)) < most and (pick == "" or int(pressed.get(id, 0)) < int(pressed.get(pick, 0))):
				pick = id
		if pick == "":
			break
		pressed[pick] = int(pressed.get(pick, 0)) + 1
		var pur := p.purse()
		var tk := p.tick()
		var nt := p.toasts.size()
		if not await p.press_card(pick):
			out("'%s' could not be pressed" % pick)
			break
		await p.idle(1.5)
		var tx := String(tl.last_card.get("body", ""))
		var again := said_before.has(tx)
		said_before[tx] = true
		news += 0 if again else 1
		word_for_word += 1 if again else 0
		out("  '%s' (%+d coppers, %d min)%s: %s%s" % [pick, p.purse() - pur, p.tick() - tk, " AGAIN WORD FOR WORD" if again else "", tx.replace("\n", " / ").left(900), "" if p.toasts.size() == nt else " || told: " + str(p.toasts.slice(nt).map(func(x: Dictionary) -> String: return String(x.text)))])
	out("the table is done after %d min: %s\n[eve]    rows left %s" % [p.tick() - t0, str(pressed), str(rows())])
	await p.close_all()
	await p.idle(0.6)
	out("gets up: sits %s, prompt '%s'" % [str(pc.on_seat()), p.hud_prompt()])
	var keys: Array = (ev.seated as Dictionary).keys()
	var spoke := 0
	for k: String in keys:
		if spoke >= 3 or not (ev.seated as Dictionary).has(k):
			continue
		var s: Dictionary = ev.seated[k]
		var at: Vector3 = s["pos"]
		var d := await p.walk_keys(at, 1.0, 8.0)
		p.look_at(at)
		await p.idle(0.8)
		var pr := p.hud_prompt()
		await p.key("E")
		await p.idle(1.2)
		var page := " | ".join(on_screen()).left(700)
		var talk := SettlementTalk.of(p.v)
		out("  to %s, %.1f m: '%s' -> talk open %s: %s" % [s["name"], d, pr, str(talk.is_open()), page])
		spoke += 1
		await p.close_all()
	out("where he stands: %.1f m from the inn's door, on the floor %s" % [pc.global_position.distance_to(tap["pos"]), str(pc.is_on_floor())])


## Up to bed as the page words it: the table's own row, or the house's.
func bed() -> void:
	var tk := p.tick()
	var nt := p.toasts.size()
	for _k in 6:
		if p.tick() - tk > 240:
			break
		if p.card_ids().is_empty():
			if not p.hud_prompt().contains(String(tap["name"])):
				await to_door()
			await p.key("E")
			await p.idle(1.2)
		var ids := p.card_ids()
		var c := ""
		for w: String in ["sleep", "beds", "evening:bed", "bed", "room", "evening:sit", "wait_hour"]:
			for id: String in ids:
				if c == "" and id.contains(w) and not id.contains("haunted") and not id.contains("lift"):
					c = id
		if c == "":
			out("no bed on this card %s" % str(ids))
			await p.close_all()
			continue
		await p.press_card(c)
		await p.idle(1.5)
		out("bed: presses '%s' of %s: %s" % [c, str(ids), " | ".join(on_screen()).left(500)])
	var la: RealmLauncher = p.j.launcher
	var tv := Time.get_ticks_msec()
	while la.is_veiled() and Time.get_ticks_msec() - tv < 90000:
		await process_frame
	await p.idle(2.0)
	out("WAKES after %d min: %s || told %s" % [p.tick() - tk, " | ".join(on_screen()).left(900), str(p.toasts.slice(nt).map(func(x: Dictionary) -> String: return String(x.text)))])
	await p.close_all()
	if hour() < 5.0 or hour() > 17.0:
		out("NO NIGHT HAS GONE BY")
		ValleyOrientation.pass_minutes(p.v, int(fposmod(7.0 - hour(), 24.0) * 60.0))      # HARNESS
		await p.idle(3.0)


## What the morning has of the evening: who waits at the door, what the lanes say; then on to the next evening.
func day_between() -> void:
	ValleyOrientation.pass_minutes(p.v, int(maxf(7.6 - hour(), 0.0) * 60.0))
	await p.idle(2.0)
	await to_door()
	out("the morning's screen: %s" % " | ".join(on_screen()).left(500))
	var n := 0
	for o: Dictionary in folk_all():
		if n < 4 and p.v.player_actor.global_position.distance_to(o.pos) < 45.0:
			n += 1
			await one(o)
	for k: String in ["J", "M"]:
		await p.key(k)
		await p.idle(1.0)
		print("[eve] page %s: %s" % [k, " | ".join(on_screen()).left(900)])
		await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(18.3 - hour(), 24.0) * 60.0))      # HARNESS: the day goes by
	await p.idle(3.0)
	await p.close_all()
