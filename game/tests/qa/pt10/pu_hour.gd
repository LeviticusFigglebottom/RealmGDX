extends "res://tests/qa/pt10/pu_base.gd"
## QA AUDIT_9, point 1, second half: the first hour out in the country, on foot, as somebody who goes by what he sees. The second
## morning, from the square out by the road to the nearest settlement and on to the next. He turns off the road for whatever stands
## within `see` metres and is marked or shows words, uses it, talks to whom he meets, fights what comes for him. Real time is kept:
## how long between two things, what they gave him. seed=N mins=N (real minutes) see=N hour=N skip=N (starts at the Nth settlement)
const RR := preload("res://tests/roadlife/test_region_ride.gd")
var mins := 25.0
var see := 45.0
var start_h := 9.0
var t0 := 0
var last_ev := 0
var events: Array = []          # [real s, clock, metres, kind, words]
var gaps: Array = []
var walked := 0.0
var last_pos := Vector3.ZERO
var visited := {}
var met := {}
var used_words := {}


func ev(kind: String, words: String) -> void:
	var s := (Time.get_ticks_msec() - t0) / 1000
	gaps.append([s - last_ev, last_ev, s, p.place()])
	last_ev = s
	events.append([s, p.clock_str(), roundi(walked), kind])
	print("[hour] %4d s | %s | %5d m | %s | hp %d purse %d | %s | %s" % [s, p.clock_str(), roundi(walked), p.place(), roundi(p.v.player_actor.hp), p.purse(), kind, words.left(700)])


func over() -> bool:
	return Time.get_ticks_msec() - t0 > int(mins * 60000.0)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("mins="):
			mins = float(s.trim_prefix("mins="))
		elif s.begins_with("see="):
			see = float(s.trim_prefix("see="))
		elif s.begins_with("hour="):
			start_h = float(s.trim_prefix("hour="))
	p = PT.new(self, "hour")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(start_h - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(3.0)
	await p.close_all()
	var dz: RegionDesign = p.v.world.region.design
	var h := p.v.player_actor.global_position
	var at_node := {}
	for rd: Dictionary in (dz.plan["roads"] as Array):
		if dz.road_splines.has(String(rd["id"])):
			var sp: PackedVector2Array = dz.road_splines[String(rd["id"])]
			at_node[String(rd["from"])] = sp[0]
			at_node[String(rd["to"])] = sp[sp.size() - 1]
	var start := ""
	for n: String in at_node:
		if start == "" or (at_node[n] as Vector2).distance_to(Vector2(h.x, h.z)) < (at_node[start] as Vector2).distance_to(Vector2(h.x, h.z)):
			start = n
	var rr: Object = RR.new()
	rr.set(&"v", p.v)
	var left_: Array = []
	var ws: Dictionary = rr.call(&"_ways", dz, start)
	for nd: Dictionary in (dz.plan["nodes"] as Array):
		if String(nd["id"]) != start and ws.has(String(nd["id"])) and String(nd["kind"]) in ["hamlet", "settlement", "town", "village"]:
			left_.append(String(nd["id"]))
	print("[hour] nodes %s" % str((dz.plan["nodes"] as Array).map(func(nd: Dictionary) -> String: return "%s/%s" % [nd["id"], nd["kind"]])))
	t0 = Time.get_ticks_msec()
	last_pos = h
	ev("sets out", "goal '%s' | %s" % [p.goal(), fire()])
	var here := start
	while not left_.is_empty() and not over():
		ws = rr.call(&"_ways", dz, here)
		var nx: String = left_[0]
		for id: String in left_:
			if float(ws[id]["d"]) < float(ws[nx]["d"]):
				nx = id
		left_.erase(nx)
		var pts: PackedVector2Array = RR._points(dz, ws[nx]["legs"])
		ev("the road to %s, %d m" % [nx, pts.size() * 2], fire())
		await along(pts)
		ev("ARRIVES at %s" % nx, fire())
		await about_town()
		here = nx
	var tail := (Time.get_ticks_msec() - t0) / 1000
	print("[hour] ==== %d real s, %d m walked, %d events, at %s %s hp %.0f purse %d" % [tail, roundi(walked), events.size(), p.place(), p.clock_str(), p.v.player_actor.hp, p.purse()])
	gaps.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("[hour] longest times with nothing: %s" % JSON.stringify(gaps.slice(0, 8)))
	print("[hour] notices %s" % JSON.stringify(p.toasts).left(5000))
	print("[hour] stuck %s" % JSON.stringify(p.stuck_spots).left(3000))
	print("[hour] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


func step_count() -> void:
	var q := p.v.player_actor.global_position
	if q.distance_to(last_pos) < 60.0:
		walked += Vector2(q.x - last_pos.x, q.z - last_pos.z).length()
	last_pos = q


func along(pts: PackedVector2Array) -> void:
	var i := 0
	while i < pts.size() - 1 and not over():
		i = mini(i + 5, pts.size() - 1)
		var y := p.v.world.ground_y_at(pts[i].x, pts[i].y)
		var left := await p.walk_keys(Vector3(pts[i].x, y, pts[i].y), 3.0, 12.0, true)
		step_count()
		if p.v._is_any_modal_open():
			ev("A PAGE OPENS by itself", fire())
			await p.close_all()
		elif left > 6.0:
			ev("STUCK", "%.1f m short of (%d,%d): %s, held %s" % [left, pts[i].x, pts[i].y, p._what_blocks(Vector3(pts[i].x, y, pts[i].y)), str(p.v.world.is_held(p.v.player_actor))])
			i = mini(i + 3, pts.size() - 1)
			p.v.world.teleport_player(p.v.player_actor, Vector3(pts[i].x, p.v.world.ground_y_at(pts[i].x, pts[i].y) + 0.1, pts[i].y))       # HARNESS
			await p.frames(3)
		await look_round()


## What a walker would stop for: a foe that comes, words on the HUD, people, a place he sees from the road.
func look_round() -> void:
	var a := p.v.player_actor
	if a.is_down():
		ev("BEATEN DOWN", fire())
		await p.idle(14.0)
		ev("wakes", fire())
		await p.close_all()
		return
	var f := p.nearest_foe(18.0)
	if not f.is_empty() and bool(f.get("aggro", f.get("hostile", true))) and not used_words.has(str(f.get("id"))):
		used_words[str(f.get("id"))] = true
		ev("A FOE", JSON.stringify(f).left(300))
		var r := await p.duel("guard", 60.0, "on the road", 20.0)
		ev("the fight is over", JSON.stringify(r).left(300))
	await words_here()
	for o: Dictionary in folk_all():
		if met.size() < 30 and not met.has(str(o.id)) and a.global_position.distance_to(o.pos) < 14.0:
			met[str(o.id)] = true
			var was := on_screen()
			await one(o)
			step_count()
			ev("a word with %s" % name_of(o), last_said + " || " + " | ".join(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text))))
			break
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	for r2: Dictionary in pls.plan_list:
		var pos: Vector3 = r2.pos
		if visited.has(String(r2.id)) or pos.distance_to(a.global_position) > see:
			continue
		visited[String(r2.id)] = true
		var back := a.global_position
		ev("sees %s, %.0f m off" % [r2.poi, pos.distance_to(back)], "")
		var l := await p.walk_keys(pos, minf(maxf(1.2, pls.reach_of(String(r2.id)) * 0.5), 3.0), 30.0, true)
		step_count()
		await p.idle(1.0)
		if p.hud_prompt() == "":
			ev("NO WORDS at %s" % r2.poi, "%.1f m from it; %s" % [l, p._what_blocks(pos) if l > 4.0 else ""])
		await words_here(true)
		await p.walk_keys(back, 2.0, 30.0, true)
		step_count()


func words_here(all := false) -> void:
	var pr := p.hud_prompt()
	if pr == "" or used_words.has(pr) or pr.containsn("talk to"):
		return
	used_words[pr] = true
	var n := p.toasts.size()
	await p.key("E")
	await p.idle(1.2)
	var la: RealmLauncher = p.j.launcher
	if la.is_veiled() or la.active_scene_id != "valley":
		var tv := Time.get_ticks_msec()
		while la.is_veiled() and Time.get_ticks_msec() - tv < 60000:
			await process_frame
		ev("words '%s' take him behind a curtain" % pr, "scene %s, dungeon %s: %s" % [la.active_scene_id, str(p.v._in_dungeon), fire()])
		return
	ev("words '%s'" % pr, "%s || %s || told %s" % [p.card_text(), str(p.card_ids()), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text)))])
	var did := 0
	for c: String in p.card_ids():
		if did >= (3 if all else 1) or ["leave", "close", "steal", "burn", "attack", "rob", "sleep", "rest", "camp"].any(func(w: String) -> bool: return c.contains(w)) or not p.card_ids().has(c):
			continue
		did += 1
		n = p.toasts.size()
		await p.press_card(c)
		await p.idle(1.2)
		ev("  he does '%s'" % c, "%s || told %s" % [p.card_text(), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text)))])
		if p.v._in_dungeon:
			ev("  and is BELOW", fire())
			await p.dungeon_round(true)
			break
	await p.close_all()


func about_town() -> void:
	var c := p.v.player_actor.global_position
	for r: float in [10.0, 22.0]:
		for k in 6:
			if over():
				return
			await p.walk_keys(Vector3(c.x + sin(k * TAU / 6.0) * r, c.y, c.z + cos(k * TAU / 6.0) * r), 2.0, 8.0, true)
			step_count()
			for q in 4:
				p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 4.0), 0, cos(q * TAU / 4.0)) * 3.0)
				await p.idle(0.25)
				await words_here(true)
			await look_round()
	ev("has seen the place", "")
