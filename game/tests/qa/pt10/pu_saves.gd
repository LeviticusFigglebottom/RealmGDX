extends "res://tests/qa/pt9/pv_saves.gd"
## QA AUDIT_9, point 3: save, go on, F9, then title and Continue, in the worst places of the open country. Compared: place, hands,
## purse, health, quest, every thing by its id, the horse, the hamlet, whether he stands on the ground and can walk on.
##   at=gallop  F5 with W and Shift held, the horse galloping on a country road
##   at=water   swimming in a river or lake of the country
##   at=half    at a place of the country half emptied (its first act done, F5, the rest done, F9: is the rest there again, once?)
##   at=fight   in the middle of a fight out on the road (HARNESS: he is set beside the nearest beasts' ground)
##   at=house   in a house of a hamlet
##   at=bridge  on a bridge of the country, on foot; at=ridebridge: in the saddle
## seed=N
var w: ValleyWorld


func full() -> Dictionary:
	var s := super()
	var a := p.v.player_actor
	var q := a.global_position
	s["ground"] = snappedf(p.v.world.ground_y_at(q.x, q.z), 0.1)
	s["hamlet"] = p.v.world.hamlet_containing(q)
	s["country"] = p.v.world.region != null
	s["over_ground"] = snappedf(q.y - p.v.world.ground_y_at(q.x, q.z), 0.1)
	return s


func down(to: Vector3) -> void:
	w = p.v.world
	w.teleport_player(p.v.player_actor, to)
	p.v.player_actor.velocity = Vector3.ZERO
	var t := Time.get_ticks_msec()
	await p.frames(5)
	while w.is_held(p.v.player_actor) and Time.get_ticks_msec() - t < 90000:
		await process_frame
	await p.idle(1.0)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("at="):
			at = s.trim_prefix("at=")
	p = PT.new(self, "pu_" + at)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(2.0)
	await p.close_all()
	w = p.v.world
	if w.region == null:
		print("[save] THE COUNTRY IS NOT ON")
		quit(1)
		return
	match at:
		"gallop":
			await gallop()
		"water":
			await water()
		"half":
			await half()
		"fight":
			await fight()
		"house":
			await house()
		"bridge", "ridebridge":
			await bridge(at == "ridebridge")
	print("[save] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	print("[save] DONE %s" % at)
	quit(0)


## A country road's stretch, outside Belorgard's own page.
func road_out() -> PackedVector2Array:
	var dz: RegionDesign = w.region.design
	var best := PackedVector2Array()
	for id: String in dz.road_splines:
		var sp: PackedVector2Array = dz.road_splines[id]
		var out := PackedVector2Array()
		for q: Vector2 in sp:
			if not Rect2(-280, -280, 560, 560).has_point(q) and p.v.world.hamlet_containing(Vector3(q.x, 0, q.y)) < 0:
				out.append(q)
		if out.size() > best.size():
			best = out
	return best


func ground(q: Vector2) -> Vector3:
	return Vector3(q.x, w.ground_y_at(q.x, q.y) + 0.1, q.y)


## In the saddle at home (HARNESS: the horse given); an arrival elsewhere takes the horse along, so he is then set down mounted.
func mount_home() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	for _k in 3:
		await p.teleport(m.body(0).global_position + Vector3(1.6, 0, 0))
		p.look_at(m.body(0).global_position)
		await p.idle(0.8)
		await p.key("E")
		await p.idle(2.0)
		if m.is_mounted(0):
			break
		await p.close_all()
		print("[save] the harness mounts him: %s" % str(m.mount(0)))
		await p.idle(1.0)
		if m.is_mounted(0):
			break
	print("[save] mounted %s" % str(m.is_mounted(0)))


## After a load: how long until his ground carries him and his keys are his (held by the world, or hanging on nothing that is his)?
func let_go(what: String) -> void:
	var t := Time.get_ticks_msec()
	var la: RealmLauncher = p.j.launcher
	while Time.get_ticks_msec() - t < 120000 and (p.v.world.is_held(p.v.player_actor) or la.is_veiled()):
		await process_frame
	print("[save] %s: let go after %d ms (held %s, veiled %s) at %s" % [what, Time.get_ticks_msec() - t, str(p.v.world.is_held(p.v.player_actor)), str(la.is_veiled()), str(p.v.player_actor.global_position.snappedf(0.1))])
	await p.idle(1.5)


func out_and_back(what: String, a: Dictionary) -> void:
	await let_go("before he leaves")
	await super.out_and_back(what, a)
	await let_go("after Continue")
	report(what + ", title and Continue, once let go", a, full())


func load_key_() -> String:
	var said: String = await p.load_key()
	await let_go("after F9")
	return said


func gallop() -> void:
	var r := road_out()
	await mount_home()
	await down(ground(r[int(r.size() * 0.4)]))
	print("[save] out on the road, mounted %s" % str(ValleyMounts.of(p.v).is_mounted(0)))
	var k := int(r.size() * 0.4)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 5000 and k < r.size() - 1:
		var q := p.v.player_actor.global_position
		while k < r.size() - 1 and Vector2(q.x, q.z).distance_to(r[k]) < 8.0:
			k += 1
		p.look_at(Vector3(r[k].x, 0, r[k].y))
		await p.frames(1)
	var a := full()
	var from := p.v.player_actor.global_position
	var said: String = await p.save_key()
	print("[save] at a gallop: he came %.1f m while saving (%s)" % [from.distance_to(p.v.player_actor.global_position), said])
	await p.idle(4.0)
	print("[save] keys still held he is %.1f m on, mounted %s" % [from.distance_to(p.v.player_actor.global_position), str(ValleyMounts.of(p.v).is_mounted(0))])
	var back: String = await load_key_()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await p.idle(3.0)
	report("at a gallop, F5 and F9", a, full(), said + " / " + back)
	print("[save] after F9 he is %.1f m from where F5 was pressed" % from.distance_to(p.v.player_actor.global_position))
	await out_and_back("at a gallop", full())
	await rides_on()


func rides_on() -> void:
	var m := ValleyMounts.of(p.v)
	var from := p.v.player_actor.global_position
	await p.close_all()
	await p.walk_keys(from + Vector3(12, 0, 6), 2.0, 8.0)
	print("[save] he goes on after it: %.1f m, mounted %s, down %s, panel '%s'" % [from.distance_to(p.v.player_actor.global_position), str(m.is_mounted(0)), str(p.v.player_actor.is_down()), p.panel()])


func water() -> void:
	var best := Vector3.INF
	var from := Vector2(road_out()[0])
	for x in range(-960, 961, 12):
		for z in range(-960, 961, 12):
			if Rect2(-300, -300, 600, 600).has_point(Vector2(x, z)):
				continue
			var wy := w.water_level_at(x, z)
			var gy := w.ground_y_at(x, z)
			if is_finite(wy) and wy - gy > 2.2 and wy - gy < 12.0 and (best == Vector3.INF or Vector2(x, z).distance_to(from) < Vector2(best.x, best.z).distance_to(from)):
				best = Vector3(x, wy - 1.2, z)
	print("[save] deep water of the country at %s, ground %.1f" % [str(best), w.ground_y_at(best.x, best.z) if best != Vector3.INF else 0.0])
	if best == Vector3.INF:
		return
	await down(best)
	Input.action_press(&"move_forward")
	await p.idle(2.0)
	print("[save] swimming %s, in water %s" % [str(p.v.player_actor.is_swimming), str(p.v.player_actor.in_water)])
	var a := full()
	var said: String = await p.save_key()
	await p.idle(4.0)
	Input.action_release(&"move_forward")
	var back: String = await load_key_()
	await p.idle(2.0)
	report("swimming, F5 and F9", a, full(), said + " / " + back)
	await out_and_back("swimming", full())
	await rides_on()


func half() -> void:
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pls.ensure_plan(p.v)
	var seen := {}
	for r: Dictionary in pls.country_list:
		if seen.has(String(r.poi)) or seen.size() >= 6:
			continue
		var q: Vector3 = r.pos
		await down(Vector3(q.x + 1.5, w.ground_y_at(q.x + 1.5, q.z) + 0.1, q.z))
		p.look_at(q)
		await p.idle(1.0)
		await p.key("E")
		await p.idle(0.8)
		var ids := p.card_ids()
		var acts := Array(ids).filter(func(c: String) -> bool: return not c.contains("leave") and not c.contains("close"))
		print("[save] %s at (%d,%d): '%s' %s" % [r.poi, q.x, q.z, p.hud_prompt(), str(ids)])
		if acts.size() < 2:
			await p.close_all()
			continue
		seen[String(r.poi)] = true
		await p.press_card(acts[0])
		await p.idle(1.0)
		await p.close_all()
		await p.key("E")
		await p.idle(0.8)
		var after1 := "%s %s" % [p.card_text().left(300), choices()]
		await p.close_all()
		var a := full()
		var said: String = await p.save_key()
		await p.key("E")
		await p.idle(0.8)
		if p.card_ids().has(acts[1]):
			await p.press_card(acts[1])
			await p.idle(1.0)
		await p.close_all()
		print("[save] the rest done: %s" % str(differ(a, full())))
		var back: String = await load_key_()
		await p.idle(3.0)
		report("%s half done, F5 and F9" % r.poi, a, full(), said + " / " + back)
		p.look_at(q)
		await p.idle(0.6)
		await p.key("E")
		await p.idle(0.8)
		var after2 := "%s %s" % [p.card_text().left(300), choices()]
		print("[save] the card as saved : %s\n[save] the card after F9 : %s\n[save] same: %s" % [after1, after2, str(after1 == after2)])
		await p.close_all()
	if seen.is_empty():
		return
	await out_and_back("at a place half emptied", full())
	pls = ValleyLife.of(p.v).provider("places") as ValleyPlaces
	await p.idle(1.0)
	await p.key("E")
	await p.idle(0.8)
	print("[save] the last place after Continue: %s %s" % [p.card_text().left(300), choices()])
	await p.close_all()


func choices() -> String:
	var card: Control = p.v.hud_orchestrator.interaction_card
	if card == null or not bool(card.call(&"is_open")):
		return "(no card)"
	return str(((card.get(&"_spec") as Dictionary).get("choices", []) as Array).map(func(c: Dictionary) -> String: return "%s%s" % [c.get("id"), "" if bool(c.get("enabled", true)) else " OFF"]))


func fight() -> void:
	var r := road_out()
	await down(ground(r[int(r.size() * 0.4)]))
	p.look_at(ground(r[int(r.size() * 0.4) + 4]))
	var we := ValleyLife.of(p.v).provider("wild") as WildEncounters
	var at2 := ground(r[int(r.size() * 0.4) + 4])
	var e: Dictionary = we.stand_at(p.v, "highwaymen", {}, at2, 2)         # HARNESS: two highwaymen stand there; the rest is his
	print("[save] highwaymen: %s" % str(e.keys().size()))
	await p.idle(1.0)
	await p.go(at2, 2.0)
	print("[save] words '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(0.8)
	print("[save] card %s %s" % [p.card_text().left(300), str(p.card_ids())])
	if p.card_ids().has("fight"):
		await p.press_card("fight")
	await p.idle(1.0)
	await p.close_all()
	await p.duel("guard", 7.0, "out in the country", 25.0)
	print("[save] in the fight: hp %.0f, foes %s, state %s" % [p.v.player_actor.hp, foes_line(), str(we.live_of(0).get("state"))])
	var a := full()
	var l := foes_line()
	var said: String = await p.save_key()
	await p.duel("guard", 8.0, "on after F5", 25.0)
	print("[save] eight seconds on: hp %.0f foes %s" % [p.v.player_actor.hp, foes_line()])
	var back: String = await load_key_()
	print("[save] foes when saved: %s\n[save] foes after F9 : %s" % [l, foes_line()])
	report("in a fight, F5 and F9", a, full(), said + " / " + back)
	await p.idle(3.0)
	print("[save] three seconds later: hp %.0f foes %s" % [p.v.player_actor.hp, foes_line()])
	await out_and_back("in a fight", full())
	print("[save] foes after Continue: %s" % foes_line())
	var res := await p.duel("guard", 60.0, "to its end", 25.0)
	we = ValleyLife.of(p.v).provider("wild") as WildEncounters
	print("[save] the fight to its end: %s hp %.0f foes %s, encounter %s, told %s" % [JSON.stringify(res).left(200), p.v.player_actor.hp, foes_line(), str(we.live_of(0).get("state")), str(p.toasts.slice(-4).map(func(x: Dictionary) -> String: return String(x.text)))])
	await rides_on()


func foes_line() -> String:
	return str(p.foes().filter(func(r: Dictionary) -> bool: return (r.pos as Vector3).distance_to(p.v.player_actor.global_position) < 40.0).map(func(r: Dictionary) -> String: return "%s hp %s at %.0f m" % [r.get("name", r.get("id", "?")), str(r.get("hp", "?")), (r.pos as Vector3).distance_to(p.v.player_actor.global_position)]))


## A spot in a hamlet with a roof over it where a body can stand.
func house() -> void:
	var sp := p.v.player_actor.get_world_3d().direct_space_state
	var done := 0
	for pl: Dictionary in w.hamlet_places:
		if int(pl["idx"]) == 0 or done >= 2:
			continue
		var c: Vector2 = pl["pos"]
		await down(ground(c))
		await p.idle(8.0)
		var spot := Vector3.INF
		var r := 6.0
		while r < 46.0 and spot == Vector3.INF:
			for k in 24:
				var q := c + Vector2(sin(k * TAU / 24.0), cos(k * TAU / 24.0)) * r
				var g := w.ground_y_at(q.x, q.y)
				var up := PhysicsRayQueryParameters3D.create(Vector3(q.x, g + 1.4, q.y), Vector3(q.x, g + 9.0, q.y))
				var dn := PhysicsRayQueryParameters3D.create(Vector3(q.x, g + 1.4, q.y), Vector3(q.x, g - 1.0, q.y))
				var hu := sp.intersect_ray(up)
				var hd := sp.intersect_ray(dn)
				if hu.is_empty() or hd.is_empty() or (hu.position as Vector3).y - (hd.position as Vector3).y < 2.2:
					continue
				var free := true
				for j in 8:
					var a2 := Vector3(sin(j * TAU / 8.0), 0, cos(j * TAU / 8.0)) * 0.7
					var o := (hd.position as Vector3) + Vector3(0, 1.0, 0)
					if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + a2)).is_empty():
						free = false
				if free:
					spot = (hd.position as Vector3) + Vector3(0, 0.1, 0)
					break
			r += 2.0
		print("[save] hamlet %d: a spot under a roof: %s" % [pl["idx"], str(spot)])
		if spot == Vector3.INF:
			continue
		done += 1
		await down(spot)
		print("[save] stands at %s, words '%s'" % [str(p.v.player_actor.global_position.snappedf(0.1)), p.hud_prompt()])
		await both("in a house of hamlet %d" % int(pl["idx"]))


func bridge(ride: bool) -> void:
	var dz: RegionDesign = w.region.design
	print("[save] bridges of the country: %d" % dz.bridges.size())
	for b: Dictionary in dz.bridges:
		var q: Variant = b["pos"]
		var at2 := Vector2(q.x, q.y if q is Vector2 else q.z)
		print("[save] a bridge at %s, deck %.1f water %.1f" % [str(at2), float(b.get("deck_y", 0)), float(b.get("water_y", 0))])
		if ride:
			var d: Vector2 = b.get("dir", Vector2(1, 0))
			await mount_home()
			await down(ground(at2 + d * (float(b.get("half_len", 8.0)) + 12.0)))
			await p.walk_keys(Vector3(at2.x, 0, at2.y), 1.5, 15.0)
		else:
			await down(Vector3(at2.x, float(b["deck_y"]) + 0.2, at2.y))
		print("[save] on it: %s, floor %s" % [str(p.v.player_actor.global_position.snappedf(0.1)), str(p.v.player_actor.is_on_floor())])
		await both("on a bridge" + (", in the saddle" if ride else ""))
		break
