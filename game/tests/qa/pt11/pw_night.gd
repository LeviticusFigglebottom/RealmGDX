extends "res://tests/qa/pt10/pu_base.gd"
## QA AUDIT_10, point 4: a night in a country inn and the morning after. He leaves the square at hour=N (HARNESS sets the clock) and
## walks by the roads to settlement idx=N, finds the inn's door, reads the card, asks everything on it that costs nothing to ask,
## takes a room, sleeps; then the morning: what he reads, who is about, what they say, what has changed; an hour in the lanes, then
## home by the same road. haunted=1: takes the other bed, where there is one. seed=N home=0 (stays there)
var idx := 1
var hour0 := 16.0
var haunted := false
var home := true


func out(t: String) -> void:
	print("[night] %s | %s | hp %d purse %d | %s" % [p.clock_str(), p.place(), roundi(p.v.player_actor.hp), p.purse(), t])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("idx="):
			idx = int(s.trim_prefix("idx="))
		elif s.begins_with("hour="):
			hour0 = float(s.trim_prefix("hour="))
		elif s == "haunted=1":
			haunted = true
		elif s == "home=0":
			home = false
	p = PT.new(self, "night%d%s" % [idx, "h" if haunted else ""])
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(hour0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(3.0)
	await p.close_all()
	var start := p.v.player_actor.global_position
	var pl := RegionPlaces.by_idx(p.v.world.hamlet_places, idx)
	var c := Vector3((pl["pos"] as Vector2).x, 0, (pl["pos"] as Vector2).y)
	out("sets out for %s: %s" % [str(pl.get("name", idx)), " | ".join(on_screen()).left(500)])
	var t := Time.get_ticks_msec()
	var n := p.toasts.size()
	var left := await travel(c, 8.0, 900.0)
	out("arrives, %.0f m short, after %d s of walking; told on the way: %s" % [left, (Time.get_ticks_msec() - t) / 1000, told(n)])
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	var inn := {}
	for b: Dictionary in tl.businesses(p.v):
		if String(b["kind"]) in ["inn", "tavern", "alehouse"] and (b["pos"] as Vector3).distance_to(c) < float(pl["radius_m"]) + 60.0:
			print("[night] a house: %s (%s, %s) %s" % [b["name"], b["kind"], b["keeper"], "open" if tl.is_open_now(p.v, b) else "SHUT"])
			if inn.is_empty() or String(b["kind"]) == "inn":
				inn = b
	if inn.is_empty():
		out("NO INN")
		quit(0)
		return
	await travel(inn["pos"], 1.6, 120.0)
	if OS.get_cmdline_user_args().has("bed=ask"):        # AUDIT_10: the keeper's own words, a step to the side of the door's
		for r: float in [0.0, 1.5, 3.0, 4.5]:
			for k in 8:
				if p.hud_prompt().contains("for a bed"):
					break
				var q0: Vector3 = (inn["pos"] as Vector3) + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * r
				await p.walk_keys(q0, 0.4, 3.0)
				await face_words("for a bed")
		out("found: '%s' %.1f m from the door" % [p.hud_prompt(), p.v.player_actor.global_position.distance_to(inn["pos"])])
	await face_words("for a bed" if OS.get_cmdline_user_args().has("bed=ask") else String(inn["name"]))
	await p.key("E")
	await p.idle(1.2)
	out("E at the inn: %s || %s" % [p.card_text(), str(p.card_ids())])
	print("[night] the whole screen: %s" % " | ".join(on_screen()).left(1800))
	var asked := 0
	for id: String in p.card_ids():                # what a guest asks for in the evening
		if asked < 4 and ["eat", "meal", "supper", "drink", "ale", "rumour", "news", "talk", "listen", "song", "tale"].any(func(w: String) -> bool: return id.contains(w)) and p.card_ids().has(id):
			asked += 1
			n = p.toasts.size()
			await p.press_card(id)
			await p.idle(1.2)
			out("  '%s': %s || %s || told %s" % [id, p.card_text(), str(p.card_ids()), told(n)])
			if p.card_ids().is_empty():
				await p.key("E")
				await p.idle(1.0)
	var before := p.tick()
	n = p.toasts.size()
	for _k in 9:                                  # until a night has gone by; by the bench hour by hour while there is no bed yet
		if p.tick() - before > 300:
			break
		if p.card_ids().is_empty():
			await p.idle(1.0)
			await face_words(String(inn["name"]))
			await p.key("E")
			await p.idle(1.2)
		var ids := p.card_ids()
		var bed := ""
		for x: String in ids:                       # the bed itself, a room, then the house's own bed page, then the bench for an hour
			if haunted and x.contains("haunted"):
				bed = x
				break
		for w: String in ["sleep", "room", "night"] if bed == "" else []:
			for x: String in ids:
				if bed == "" and x.contains(w) and not x.contains("haunted") and not x.contains("lift"):
					bed = x
		if bed == "" and bed_kinds.is_empty():
			for x: String in ids:                       # the rows of the buying page are goods: a room is the one that says so
				if x.begins_with("buy:"):
					bed_kinds.append(x)
			for bt: Button in root.find_children("*", "Button", true, false):
				if bt.is_visible_in_tree() and not bt.disabled and ["room", "bed", "straw", "loft"].any(func(w: String) -> bool: return bt.text.to_lower().contains(w)) and not bt.text.contains("nobody takes") and bt.text.to_lower().contains("night"):
					bt.pressed.emit()
					bed = "-"
					await p.idle(2.0)
					out("presses the row '%s': %s" % [bt.text, " | ".join(on_screen()).left(700)])
					break
			if bed == "-":
				continue
		if bed == "" and ids.has("buy"):
			bed = "buy"
		if bed == "":
			bed = PT.choose(ids, ["back", "service:bed:wait_hour", "service:bed"], ["leave", "haunted", "dawn"])
		if bed == "":
			out("no bed on the card %s" % str(ids))
			await p.close_all()
			continue
		await p.press_card(bed)
		await p.idle(1.5)
		out("presses '%s': %s || %s | whole: %s" % [bed, p.card_text(), str(p.card_ids()), " | ".join(on_screen()).left(700)])
	var la: RealmLauncher = p.j.launcher
	var tv := Time.get_ticks_msec()
	while la.is_veiled() and Time.get_ticks_msec() - tv < 90000:
		await process_frame
	await p.idle(2.0)
	out("WAKES after %d min: %s || told %s" % [p.tick() - before, " | ".join(on_screen()).left(1200), told(n)])
	var was := p.v.player_actor.global_position
	print("[night] he stands %.1f m from the inn's door, over the ground %.1f, indoors scene %s" % [was.distance_to(inn["pos"]), was.y - p.v.world.ground_y_at(was.x, was.z), la.active_scene_id])
	await p.close_all()
	if float(p.v.atmosphere_rig.get_hour()) < 5.5 or float(p.v.atmosphere_rig.get_hour()) > 19.0:
		out("NO NIGHT HAS PASSED; stays by the wait key")
		for _i in 4:
			await p.key("N")
			await p.idle(0.8)
			await p.press_card(PT.choose(p.card_ids(), ["wait_dawn", "wait_hour"], ["leave", "close"]))
			await p.idle(2.0)
			await p.close_all()
			if float(p.v.atmosphere_rig.get_hour()) > 5.5 and float(p.v.atmosphere_rig.get_hour()) < 19.0:
				break
	for i in 6:                                      # an hour in the lanes: who is about, what they say
		var best := {}
		var bd := 70.0
		for o: Dictionary in folk_all():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if not met.has(str(o.id)) and d < bd:
				bd = d
				best = o
		if best.is_empty():
			out("nobody about (look %d)" % (i + 1))
			await p.idle(20.0)
			continue
		met[str(best.id)] = true
		await one(best)
	await p.idle(2.0)
	out("the morning's screen: %s" % " | ".join(on_screen()).left(500))
	for k: String in ["J", "M"]:
		await p.key(k)
		await p.idle(1.0)
		print("[night] page %s: %s" % [k, " | ".join(on_screen()).left(1200)])
		await p.close_all()
	if home:
		n = p.toasts.size()
		t = Time.get_ticks_msec()
		left = await travel(start, 6.0, 900.0)
		out("home, %.0f m short, %d s; told on the way: %s" % [left, (Time.get_ticks_msec() - t) / 1000, told(n)])
		print("[night] at home he reads: %s" % " | ".join(on_screen()).left(600))
	print("[night] saves: %s" % (await p.save_key()))
	print("[night] stops %s" % JSON.stringify(way_stops).left(3000))
	print("[night] notices %s" % JSON.stringify(p.toasts).left(6000))
	print("[night] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


var met := {}
var bed_kinds: Array = []


func told(n: int) -> String:
	return str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(160)))


func face_words(nm: String) -> void:
	for q in 12:
		p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 12.0), 0, cos(q * TAU / 12.0)) * 3.0)
		await p.idle(0.2)
		if p.hud_prompt().contains(nm):
			break
	out("at the door: '%s'" % p.hud_prompt())
