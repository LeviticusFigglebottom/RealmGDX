extends "res://tests/qa/pt10/pu_base.gd"
## QA AUDIT_9, point 2: a hamlet of the open country by the hour. idx=N (roster index, 1..) hours=8,13,19,23,3 seed=N.
## At each hour: who is out, how many can be talked to, every house's trade (TownLife's list) with its door, its words, whether it is
## open, its card and each of its first pages pressed; every other word the HUD shows on a grid over the ground. He is set down at
## the doors (HARNESS), the rest is his keys. Then the seven questions: sleep, eat, sell, mend, ask, work, trouble.
var idx := 1
var hours: Array = [8.0, 13.0, 19.0, 23.0]
var grid := true
var doors := true
var ever := {}


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("idx="):
			idx = int(s.trim_prefix("idx="))
		elif s.begins_with("hours="):
			hours = Array(s.trim_prefix("hours=").split(",")).map(func(x: String) -> float: return float(x))
		elif s == "doors=0":
			doors = false
		elif s == "grid=0":
			grid = false
	p = PT.new(self, "hamlet%d" % idx)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var hs: Array = p.v.session.valley_map.hamlets
	print("[ham] the country's settlements: %s" % str(hs.map(func(h: Dictionary) -> String: return "%s (%s)" % [h.get("name"), str(h.get("population", "?"))])))
	var pl := RegionPlaces.by_idx(p.v.world.hamlet_places, idx)
	var c := Vector3((pl["pos"] as Vector2).x, 0, (pl["pos"] as Vector2).y)
	c.y = p.v.world.ground_y_at(c.x, c.z)
	print("[ham] ######## %s at (%d,%d), radius %.0f" % [(hs[idx] as Dictionary).get("name"), c.x, c.z, pl["radius_m"]])
	for h: float in hours:
		await p.close_all()
		ValleyOrientation.pass_minutes(p.v, int(fposmod(h - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))            # HARNESS
		await p.idle(1.0)
		await p.close_all()
		await down(c)
		await p.idle(6.0)
		await at_hour(c, float(pl["radius_m"]), h == hours[0])
	print("[ham] ==== every word the HUD showed: %s" % str(ever.keys()))
	print("[ham] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


func down(to: Vector3) -> void:
	var w := p.v.world
	w.teleport_player(p.v.player_actor, Vector3(to.x, w.ground_y_at(to.x, to.z) + 0.1, to.z))
	p.v.player_actor.velocity = Vector3.ZERO
	var t := Time.get_ticks_msec()
	await p.frames(5)
	while w.is_held(p.v.player_actor) and Time.get_ticks_msec() - t < 60000:
		await process_frame


func at_hour(c: Vector3, rad: float, first: bool) -> void:
	var lv := p.v
	var folk: Array = folk_all().filter(func(o: Dictionary) -> bool: return (o.pos as Vector3).distance_to(c) < rad + 30.0)
	print("[ham] ===== %s at %s: %d people out: %s" % [p.place(), p.clock_str(), folk.size(), str(folk.map(func(o: Dictionary) -> String: return name_of(o)))])
	print("[ham] on the screen: %s" % " | ".join(on_screen()).left(400))
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var bs: Array = tl.businesses(lv).filter(func(b: Dictionary) -> bool: return (b["pos"] as Vector3).distance_to(c) < rad + 40.0)
	print("[ham] houses with a trade: %s" % str(bs.map(func(b: Dictionary) -> String: return "%s/%s/%s %s" % [b["name"], b["kind"], b["keeper"], "open" if tl.is_open_now(lv, b) else "SHUT"])))
	var n := 0
	for o: Dictionary in folk:
		if n >= (12 if not doors else 5):
			break
		n += 1
		await one(o)
	for b: Dictionary in (bs if doors else []):
		await door(tl, b, first)
	if grid:
		await words_grid(c, rad, first)


func door(tl: TownLife, b: Dictionary, deep: bool) -> void:
	var at: Vector3 = b["pos"]
	await down(at + Vector3(0.6, 0, 0.6))
	var pr := ""
	for q in 8:
		p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 8.0), 0, cos(q * TAU / 8.0)) * 3.0)
		await p.idle(0.15)
		if p.hud_prompt().contains(String(b["name"])) or (pr == "" and p.hud_prompt() != ""):
			pr = p.hud_prompt()
			if pr.contains(String(b["name"])):
				break
	print("[ham]  DOOR %s (%s, %s) %s: '%s'" % [b["name"], b["kind"], b["keeper"], "open" if tl.is_open_now(p.v, b) else "SHUT", pr])
	if pr == "":
		return
	ever[pr] = p.clock_str()
	await p.key("E")
	await p.idle(0.8)
	print("[ham]    card %s || %s" % [p.card_text().left(420), str(p.card_ids())])
	if true:
		for id: String in p.card_ids():
			if ["leave", "close", "steal", "burn", "attack", "rob", "forge", "cut_purse", "lift", "skim", "cheat", "hangover", "bribe", "pick", "break"].any(func(w: String) -> bool: return id.contains(w)):
				continue
			if not p.card_ids().has(id):
				await p.close_all()
				await p.key("E")
				await p.idle(0.6)
			if not p.card_ids().has(id):
				continue
			var lab := label_of(id)
			var pu := p.purse()
			var m := p.tick()
			var hp := p.v.player_actor.hp
			var n := p.toasts.size()
			await p.press_card(id)
			await p.idle(0.9)
			print("[ham]      '%s' (%s): purse %+d, %d min, hp %+d | %s || %s | told %s" % [id, lab, p.purse() - pu, p.tick() - m, roundi(p.v.player_actor.hp - hp), p.card_text().left(260), str(p.card_ids()).left(200), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(110)))])
			if not deep:
				break
	await p.close_all()


func label_of(id: String) -> String:
	var card: Control = p.v.hud_orchestrator.interaction_card
	for ch: Variant in ((card.get(&"_spec") as Dictionary).get("choices", []) as Array):
		if ch is Dictionary and String((ch as Dictionary).get("id", "")) == id:
			return "%s; %s%s" % [(ch as Dictionary).get("text", ""), (ch as Dictionary).get("hint", ""), "" if bool((ch as Dictionary).get("enabled", true)) else " OFF"]
	return "?"


## Every four metres over the ground, four ways to look: which words come up?
func words_grid(c: Vector3, rad: float, first: bool) -> void:
	var found := {}
	var r := minf(rad, 44.0)
	var t := Time.get_ticks_msec()
	var x := -r
	while x <= r and Time.get_ticks_msec() - t < 240000:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r:
				var q := Vector3(c.x + x, 0, c.z + z)
				p.v.world.teleport_player(p.v.player_actor, Vector3(q.x, p.v.world.ground_y_at(q.x, q.z) + 0.1, q.z))
				for k in 2:
					p.look_at(q + Vector3(0, 0, 3.0 if k == 0 else -3.0))
					await p.frames(9)
					var pr := p.hud_prompt()
					if pr != "" and not found.has(pr) and not pr.containsn("talk to"):
						found[pr] = q
			z += 4.5 if first else 9.0
		x += 4.5 if first else 9.0
	print("[ham] words on the ground: %s" % str(found.keys()))
	for pr2: String in found:
		if ever.has(pr2):
			continue
		ever[pr2] = p.clock_str()
		await down(found[pr2])
		for k in 8:
			p.look_at(p.v.player_actor.global_position + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 3.0)
			await p.idle(0.15)
			if p.hud_prompt() == pr2:
				break
		if p.hud_prompt() == "":
			continue
		var pr3 := p.hud_prompt()
		await p.key("E")
		await p.idle(1.0)
		print("[ham]  WORDS '%s' -> %s || %s || %s" % [pr3, p.card_text().left(300), str(p.card_ids()), str(p.toasts.slice(-2).map(func(x2: Dictionary) -> String: return String(x2.text).left(120)))])
		await p.close_all()
