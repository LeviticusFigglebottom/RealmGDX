extends SceneTree
## QA, row 4, with the open country switched on (REALM_REGION=1): by the wayfarers' waystone to the towns within reach.
## In each: how long the road took on his clock and on the wall, what answers to E within 110 m of where he stands, every
## card read, three people spoken to; then on by the town's road post, or home.
##   REALM_REGION=1 ... --script res://tests/qa2/qa_play_towns.gd -- towns=3
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var p: QP
var been := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func scan(label: String, r: float) -> Dictionary:
	var c := p.v.player_actor.global_position
	var pts := {}
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			LJ.stand(p.v, Vector3(c.x + x, 0.0, c.z + z))
			for yaw: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				p.v.player_actor.face_yaw = yaw
				var t := p.v.interact_target()
				if t.is_empty():
					continue
				var id := String(t.get("id", ""))
				var at: Vector3 = t.get("pos", Vector3.ZERO)
				var d := Vector2(at.x - c.x - x, at.z - c.z - z).length()
				if not pts.has(id) or d < float(pts[id]["d"]):
					pts[id] = {"id": id, "kind": String(t.get("kind", "")), "prompt": p.v.interact_prompt(), "stand": Vector3(c.x + x, 0.0, c.z + z), "at": at, "yaw": yaw, "d": d}
			z += 2.0
		x += 2.0
		if int(x) % 20 == 0:
			await p.frames(1)
	LJ.stand(p.v, c)
	await p.frames(10)
	print("TOWN|%s|%d things answer" % [label, pts.size()])
	return pts


func trips() -> Array:
	return (p.read_card().get("choices", []) as Array).filter(func(x: Dictionary) -> bool: return String(x.id).begins_with("trip_") and bool(x.on))


func _run() -> void:
	p = QP.new(self, "towns")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	p.points["post"] = {"id": "rehost:waystone:admiralty_wayfarer_post", "kind": "rehost", "prompt": "", "stand": Vector3(-51.5, 0, 1), "at": Vector3(-53, 0, 1), "yaw": 0.0, "d": 0.0}
	await p.survey("arrival")
	for id0: String in p.points:
		if id0.contains("wayfarer") or String(p.points[id0].get("prompt", "")).containsn("wayfarer") or id0.contains("travel:post"):
			print("TOWN|the post: %s '%s' at %s" % [id0, p.points[id0].get("prompt", ""), str(p.points[id0].get("at"))])
			p.points["post"] = p.points[id0]
	print("TOWN|Belorgard|at %s, country %s" % [str(p.v.player_actor.global_position), str(p.v.world.region != null)])
	var post: Dictionary = p.points["post"]
	for k in int(arg("towns", "3")):
		LJ.stand(p.v, post["stand"], post["at"])          # HARNESS: set down at the post; the walk to it is not what is asked
		await p.frames(30)
		if not await p.go_to_point(post):
			print("TOWN|the post does not answer: '%s' at %s" % [p.hud_prompt(), str(p.v.player_actor.global_position)])
			break
		await p.press(&"interact")
		await p.frames(10)
		for _t in 3:                                     # the gate's toll, or whoever stops him there
			if not trips().is_empty() or not p.card_open():
				break
			print("TOWN|before the post: %s: %s" % [p.read_card().get("title", ""), String(p.read_card().get("body", "")).left(300)])
			await p.click_choice(["pay", "leave", "say nothing"])
			await p.frames(30)
			await p.close_all()
			LJ.stand(p.v, post["stand"], post["at"])
			await p.frames(20)
			p.v.player_actor.face_yaw = float(post.yaw)
			await p.press(&"interact")
			await p.frames(15)
		var ts := trips()
		print("TOWN|roads offered: %s" % str((p.read_card().get("choices", []) as Array).map(func(x: Dictionary) -> String: return String(x.text))))
		ts = ts.filter(func(x: Dictionary) -> bool: return not been.has(String(x.text).get_slice(" to ", 1).get_slice(" (", 0)))
		if ts.is_empty():
			break
		var name := String(ts[0].text).get_slice(" to ", 1).get_slice(" (", 0)
		been[name] = true
		var t0 := p.tick()
		var w0 := Time.get_ticks_msec()
		var from := p.v.player_actor.global_position
		await p.click_choice([String(ts[0].id)])
		var worst := 0
		for _i in 600:
			var f0 := Time.get_ticks_msec()
			await process_frame
			worst = maxi(worst, Time.get_ticks_msec() - f0)
		var road := p.read_card()
		print("TOWN|%s|%+d min, %.1f s on the wall, worst frame %d ms, %.0f m from where he was; on the screen: %s: %s | %s" % [name, p.tick() - t0, (Time.get_ticks_msec() - w0) / 1000.0, worst, from.distance_to(p.v.player_actor.global_position),
			road.get("title", ""), String(road.get("body", "")).left(400), str((road.get("choices", []) as Array).map(func(x: Dictionary) -> String: return String(x.text)))])
		for w: String in ["pay", "go on", "leave", "nod", "wait", "ok"]:            # men on the road: he pays and passes
			if p.card_open():
				await p.click_choice([w])
				await p.frames(20)
		await p.close_all()
		await p.idle(6.0)
		var pts := await scan(name, 90.0)
		var ids: Array = pts.keys()
		ids.sort()
		for id: String in ids:
			print("   %-46s %-12s %s" % [id.left(46), pts[id].kind, pts[id].prompt])
		var talked := 0
		var homes := {}
		var last := ["home_", "talk"]                   # shops and services while they are open; houses and talk after them
		ids.sort_custom(func(a: String, b: String) -> bool:
			var ra := int(last.any(func(x: String) -> bool: return a.begins_with(x)))
			var rb := int(last.any(func(x: String) -> bool: return b.begins_with(x)))
			return ra < rb if ra != rb else a < b)
		for id2: String in ids:
			var pt: Dictionary = pts[id2]
			var person := String(pt.kind) == "talk" or id2.begins_with("talk")
			if person and talked >= 3:
				continue
			var hk := String(pts[id2].prompt).get_slice(" of ", 0).get_slice("Trade with", 0)
			if hk == "" or id2.begins_with("home_"):        # three of a kind are enough
				homes[hk] = int(homes.get(hk, 0)) + 1
				if int(homes[hk]) > 3:
					continue
			if not await p.go_to_point(pt):
				print("  GONE|%s" % id2)
				continue
			await p.press(&"interact")
			await p.frames(30)
			if p.card_open():
				var c := p.read_card()
				print("  CARD|%s|%s: %s|%s" % [id2, c.title, String(c.body).replace("\n", " ").left(260), str((c.choices as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.text).left(60)))])
			else:
				var o: Array = []
				p.visible_text(p.v.hud_orchestrator, o)
				print("  OPEN|%s|%s|%s|told %s" % [id2, p.modal_state(), str(o).left(500), str(p.new_toasts())])
				talked += int(person)
			await p.close_all()
		var next: Array = ids.filter(func(i: String) -> bool: return i.begins_with("travel:post") or String(pts[i].prompt).containsn("road post") or String(pts[i].prompt).containsn("wayfarers"))
		if next.is_empty():
			print("TOWN|%s|no road post found: he cannot go on" % name)
			break
		post = pts[next[0]]
	print("TOWNS DONE %s" % p.clock())
	quit(0)


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d
