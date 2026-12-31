extends "res://tests/qa/pt10/pu_saves.gd"
## QA AUDIT_11, point 4: he drowns. From New Journey, free, by keys: down to the millpond, W into the water, the crouch key held until it is
## over. Each sentence and each second of it is written down as it stands on the screen; where he wakes, who stands there, what it cost, what E
## gives beside Osric, whether anybody in the town speaks of it, the journal; F5 and F9 after it. Then once more, far from Wade (river=1:
## the country's deep water; armour=1: in the heaviest he has; often=N times in the pond). seed=N
var river := false
var times := 1


func out(t: String) -> void:
	print("[drown] %s | %s | hp %d purse %d | %s" % [p.clock_str(), p.place(), roundi(p.v.player_actor.hp), p.purse(), t])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s == "river=1":
			river = true
		elif s.begins_with("often="):
			times = int(s.trim_prefix("often="))
	p = PT.new(self, "drown%s" % ("r" if river else ""))
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	w = p.v.world
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(2.0)
	await p.close_all()
	var vw := ValleyWater.of(p.v)
	for n in times:
		if river:
			var best := deep()
			out("deep water of the country at %s, %.0f m from Wade" % [str(best), best.distance_to(vw.post_pos)])
			await down(best)
		else:
			await p.go(Vector3(-52.0, 0, 18.0), 2.0, true)
			out("on the bank: %s" % " | ".join(on_screen()).left(400))
			await p.walk_keys(Vector3(-80.0, 0, 30.0), 3.0, 40.0)
			out("in the water: swims %s at %s: %s" % [str(p.v.player_actor.is_swimming), str(p.v.player_actor.global_position.snappedf(0.1)), " | ".join(on_screen()).left(400)])
		await once(vw, n)
	print("[drown] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	print("[drown] DONE")
	quit(0)


## Seconds of the game's own time (a loaded machine takes several ticks a picture).
func secs(from: int) -> float:
	return float(Engine.get_physics_frames() - from) / float(Engine.physics_ticks_per_second)


func deep() -> Vector3:
	var best := Vector3.INF
	var from := Vector2(road_out()[0])
	for x in range(-960, 961, 12):
		for z in range(-960, 961, 12):
			if Rect2(-300, -300, 600, 600).has_point(Vector2(x, z)):
				continue
			var wy := w.water_level_at(x, z)
			var gy := w.ground_y_at(x, z)
			if is_finite(wy) and wy - gy > 2.2 and wy - gy < 12.0 and (best == Vector3.INF or Vector2(x, z).distance_to(from) < Vector2(best.x, best.z).distance_to(from)):
				best = Vector3(x, wy - 1.0, z)
	return best


func once(vw: ValleyWater, n: int) -> void:
	var a := p.v.player_actor
	var before := full()
	var t0 := p.tick()
	var last := ""
	Input.action_press(&"crouch")
	var f0 := Engine.get_physics_frames()
	var t := 0.0
	while t < 60.0 and not a.is_down():
		await p.frames(4)
		t = secs(f0)
		var now := " | ".join(on_screen())
		if now != last:
			last = now
			var st: Dictionary = p.v.session.swim.state_of(p.v.local_slot)
			out("under %.1f s: air %.0f, health %.0f: %s" % [t, float(st.get("breath", -1.0)), a.vitals.hp, now.left(350)])
	Input.action_release(&"crouch")
	out("DOWN %s after %.1f s: %s" % [str(a.is_down()), t, " | ".join(on_screen()).left(400)])
	t = 0.0
	f0 = Engine.get_physics_frames()
	last = ""
	while t < 45.0:
		await p.frames(4)
		t = secs(f0)
		var now2 := " | ".join(on_screen())
		if now2 != last:
			last = now2
			out("+%.1f s, down %s: %s" % [t, str(a.is_down()), now2.left(500)])
	var q := a.global_position
	out("AWAKE at %s, %.1f m from Wade's post, %d min gone, wet %.2f, in water %s, on the floor %s, defeat %s" % [str(q.snappedf(0.1)), q.distance_to(vw.post_pos), p.tick() - t0, a.rig.wetness, str(a.in_water), str(a.is_on_floor()), str(p.v.last_defeat).left(400)])
	print("[drown] changed: %s" % str(differs(before, full())))
	await p.close_all()
	if q.distance_to(vw.post_pos) < 12.0:
		p.look_at(vw.wade_pos())
		await p.idle(0.8)
		out("beside Osric, where he wakes: '%s'" % p.hud_prompt())
		if p.hud_prompt() == "":
			for r: float in [1.2, 0.6]:
				await p.walk_keys(vw.wade_pos(), r, 5.0)
				p.look_at(vw.wade_pos())
				await p.idle(0.8)
				out("up to him, %.1f m from him, %.1f m from his post: '%s'" % [a.global_position.distance_to(vw.wade_pos()), a.global_position.distance_to(vw.post_pos), p.hud_prompt()])
				if p.hud_prompt() != "":
					break
		await p.key("E")
		await p.idle(1.2)
		out("E: %s || rows %s | whole %s" % [p.card_text(), str(p.card_ids()), " | ".join(on_screen()).left(700)])
		for id: String in p.card_ids():
			if ["talk", "thank", "word", "ask"].any(func(x: String) -> bool: return id.contains(x)):
				await p.press_card(id)
				await p.idle(1.0)
				out("  '%s': %s" % [id, p.card_text()])
				break
		await p.close_all()
	var c := full()
	var s1: String = await p.save_key()
	await p.idle(2.0)
	var s2: String = await load_key_()
	await p.idle(2.0)
	report("after drowning %d, F5 and F9" % (n + 1), c, full(), s1 + " / " + s2)
	if n > 0 or river:
		await rides_on()
		return
	var k := 0
	for o: Dictionary in folk_all_near():                        # does anybody speak of it?
		if k < 5:
			k += 1
			await one(o)
	await p.key("J")
	await p.idle(1.0)
	print("[drown] page J: %s" % " | ".join(on_screen()).left(1200))
	await p.close_all()


func folk_all_near() -> Array:
	var o: Array = p.v._deeds_presenter().observers().duplicate()
	o.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return p.v.player_actor.global_position.distance_to(x.pos) < p.v.player_actor.global_position.distance_to(y.pos))
	return o


func differs(a: Dictionary, b: Dictionary) -> Array:
	var r: Array = []
	for k: String in a:
		if str(a[k]) != str(b.get(k)):
			r.append("%s: %s -> %s" % [k, str(a[k]).left(200), str(b.get(k)).left(200)])
	return r


# as pq_folk has them (that one stands in another family of drivers)
func on_screen() -> Array:
	var r: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 1 and not r.has(t):
			r.append(t)
	return r


func one(o: Dictionary) -> void:
	for _t in 3:
		var at := where_now(str(o.id))
		if at == Vector3.INF or p.v.player_actor.global_position.distance_to(at) < 2.4:
			break
		await p.go(at, 1.5, false)
	var at2 := where_now(str(o.id))
	if at2 == Vector3.INF:
		return
	p.look_at(at2)
	await p.idle(0.8)
	var pr := p.hud_prompt()
	await p.key("E")
	await p.idle(1.4)
	out("speaks with %s: '%s': %s" % [str(o.get("name", o.id)), pr, " | ".join(on_screen()).left(700)])
	await p.close_all()


func where_now(id: String) -> Vector3:
	for o: Dictionary in p.v._deeds_presenter().observers():
		if str(o.id) == id:
			return o.pos
	return Vector3.INF
