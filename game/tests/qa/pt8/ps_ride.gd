extends SceneTree
## QA AUDIT_8, the lead's order of 24 December 12:35 ET: from home to a far city on horseback by keys (W, Shift, the mouse), with
## the open country on, along the plan's own roads. Every 100 m: hour, land, speed, slowest frame, whom and what he passed. Where
## he sticks it is said where and on what, and only then is he set on (HARNESS). way=far|city (the farthest settlement, or the
## greatest), max_m=N, home=1 rides back as well. REALM_REGION=1 in the environment.
const Plan_ := preload("res://world/region/region_plan.gd")
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const RR := preload("res://tests/roadlife/test_region_ride.gd")
var p: PT
var way := "city"
var max_m := 1.0e9
var hour := -1.0
var ends: Array = []
var slow: Array = []           # [ms, metre, where]
var held_ms := 0
var holds: Array = []           # each time the world held him for missing ground: [metre, ms, where]
var stucks: Array = []
var met := {}
var passed := {}
var lands: Array = []
var empty_from := 0.0
var bare: Array = []           # [metres, from, to]: nothing to stop for within 60 m
var ridden := 0.0
var words := {}
var foes_seen := {}
var hp_low := 999.0
var walls: Array = []           # unseen walls: a page's or a site's fence across the next 12 m of the road: [metre, where, box, how long ms]
var wall_t := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("way="):
			way = s.trim_prefix("way=")
		elif s.begins_with("max_m="):
			max_m = float(s.trim_prefix("max_m="))
		elif s.begins_with("hour="):                              # hour=21: he waits at the stable until then (N's own way of passing time)
			hour = float(s.trim_prefix("hour="))
	p = PT.new(self, "ride_" + way)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var w := p.v.world
	if w.region == null or w.region.design == null:
		print("[ride] THE COUNTRY IS NOT ON")
		quit(1)
		return
	var dz: RegionDesign = w.region.design
	var by_plan := {}
	var roster: Array = p.v.session.valley_map.hamlets
	for i in roster.size():
		by_plan[String((roster[i] as Dictionary).get("plan_id", ""))] = roster[i]
	if not roster.is_empty():
		print("[ride] a settlement's keys %s" % str((roster[0] as Dictionary).keys()))
	var at_node := {}                                       # node -> Vector2, from the roads' own ends
	for rd: Dictionary in (dz.plan["roads"] as Array):
		if dz.road_splines.has(String(rd["id"])):
			var sp: PackedVector2Array = dz.road_splines[String(rd["id"])]
			at_node[String(rd["from"])] = sp[0]
			at_node[String(rd["to"])] = sp[sp.size() - 1]
	var h := p.v.player_actor.global_position
	var start := ""
	for n: String in at_node:
		if start == "" or (at_node[n] as Vector2).distance_to(Vector2(h.x, h.z)) < (at_node[start] as Vector2).distance_to(Vector2(h.x, h.z)):
			start = n
	var rr: Object = RR.new()                                   # (its shortest ways only; it never runs)
	rr.set(&"v", p.v)
	var ways: Dictionary = rr.call(&"_ways", dz, start)
	var goal := ""
	var gd := -1.0
	for nd: Dictionary in (dz.plan["nodes"] as Array):
		var id := String(nd["id"])
		var row: Dictionary = by_plan.get(String(nd.get("ref", "")), by_plan.get(id, {}))
		if row.is_empty() or not ways.has(id):
			continue
		var d := float(ways[id]["d"])
		var pop := float(row.get("population", row.get("pop", 0)))
		print("[ride] settlement %s (%s, tier %s, %d souls): %.0f m by road" % [row.get("name"), nd["kind"], str(row.get("tier", row.get("kind", "?"))), int(pop), d])
		var score := d if way == "far" else pop * 100.0 + d * 0.001
		if score > gd and d > 300.0:
			gd = score
			goal = id
	if goal == "":
		print("[ride] no settlement can be reached by road from %s" % start)
		quit(1)
		return
	var kinds_n := {}
	for nd: Dictionary in (dz.plan["nodes"] as Array):
		kinds_n[String(nd["kind"])] = int(kinds_n.get(String(nd["kind"]), 0)) + 1
	print("[ride] the plan's nodes %s; bounds %s" % [str(kinds_n), str(dz.plan.get("bounds", dz.plan.get("extent", "?")))])
	var pts := PackedVector2Array()
	var here := start
	if way == "tour":                                           # every settlement by road, nearest first, and home again
		var left_: Array = []
		for nd: Dictionary in (dz.plan["nodes"] as Array):
			var id := String(nd["id"])
			if id != start and ways.has(id) and (by_plan.has(String(nd.get("ref", ""))) or by_plan.has(id)):
				left_.append(id)
		left_.append(start)
		while not left_.is_empty():
			var ws: Dictionary = rr.call(&"_ways", dz, here)
			var nx := ""
			for id: String in left_:
				if (id != start or left_.size() == 1) and (nx == "" or float(ws[id]["d"]) < float(ws[nx]["d"])):
					nx = id
			print("[ride] tour: %s to %s, %.0f m" % [here, nx, float(ws[nx]["d"])])
			pts.append_array(RR._points(dz, ws[nx]["legs"]))
			here = nx
			left_.erase(nx)
	else:
		pts = RR._points(dz, ways[goal]["legs"])
	print("[ride] from node %s to %s: %d m" % [start, goal if way != "tour" else "home again", pts.size() * 2])
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")                       # HARNESS: the horse is his
	await p.go(m.stable_anchor(), 1.5)
	await p.key("E")
	await p.idle(0.6)
	print("[ride] at the stable: %s %s" % [p.card_text().left(200), str(p.card_ids())])
	if p.card_ids().has("saddle"):
		await p.press_card("saddle")
	await p.close_all()
	await p.idle(3.0)
	for _k in 3:
		if m.is_mounted(0):
			break
		await p.go(m.body(0).global_position, 1.8)
		await p.key("E")
		await p.idle(2.0)
		if not m.is_mounted(0):
			await p.close_all()
			await p.walk_keys(p.v.player_actor.global_position + Vector3(4, 0, -6), 0.8, 5.0)
			await p.key("H")
			await p.idle(6.0)
	print("[ride] in the saddle by keys: %s" % str(m.is_mounted(0)))
	if not m.is_mounted(0):
		print("[ride] by the harness: %s" % str(m.mount(0)))
		await p.idle(1.0)
	ridden = 0.0
	if hour >= 0.0:
		var now := float(p.v.atmosphere_rig.get_hour())
		var r := ValleyOrientation.pass_minutes(p.v, int(fposmod(hour - now, 24.0) * 60.0))         # HARNESS: the hours pass
		await p.idle(2.0)
		await p.close_all()
		print("[ride] it is %s now, mounted %s" % [p.clock_str(), str(m.is_mounted(0))])
	await go_along(pts, m)
	report("there")
	quit(0)


func land_at(x: float, z: float) -> String:
	return Plan_.dominant_biome_at(p.v.world.region.design.plan, x, z)


func go_along(pts: PackedVector2Array, m: ValleyMounts) -> void:
	var a := p.v.player_actor
	var vp := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	var rl := ValleyLife.of(p.v).provider("roadlife") as RoadLife
	var i := 0
	var t0 := Time.get_ticks_msec()
	var last := a.global_position
	var last_t := Time.get_ticks_usec()
	var best_i := 0
	var best_t := Time.get_ticks_msec()
	var mark := 0.0
	var mark_t := t0
	var worst := 0.0
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while i < pts.size() - 1 and ridden < max_m:
		var at := Vector2(a.global_position.x, a.global_position.z)
		while i < pts.size() - 1 and at.distance_to(pts[i]) < 7.0:
			i += 1
		p.look_at(Vector3(pts[i].x, 0, pts[i].y))
		await process_frame
		p.observe()
		var nt := Time.get_ticks_usec()
		var ms := (nt - last_t) / 1000.0
		last_t = nt
		worst = maxf(worst, ms)
		if ms > 100.0:
			slow.append([roundi(ms), roundi(ridden), "(%d,%d)" % [at.x, at.y]])
		if p.v.world.is_held(a):
			held_ms += int(ms)
			if holds.is_empty() or Time.get_ticks_msec() - int(holds[-1][3]) > 400:
				holds.append([roundi(ridden), 0, "(%d,%d)" % [a.global_position.x, a.global_position.z], 0])
			holds[-1][1] += int(ms)
			holds[-1][3] = Time.get_ticks_msec()
		ridden += Vector2(a.global_position.x - last.x, a.global_position.z - last.z).length()
		last = a.global_position
		var hp := p.hud_prompt()
		if hp != "" and not words.has(hp):
			words[hp] = roundi(ridden)
		if p.v.world.region != null:
			var ahead := Vector3(pts[i].x, a.global_position.y + 1.0, pts[i].y) - a.global_position
			var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.0, 0), a.global_position + Vector3(0, 1.0, 0) + Vector3(ahead.x, 0, ahead.z).normalized() * 12.0)
			q.exclude = [a.get_rid()]
			var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
			var box := Vector3.ZERO
			if not hit.is_empty() and hit.collider is StaticBody3D and (hit.collider as Node).get_parent().name == &"RegionPager":
				for cs: Node in (hit.collider as Node).get_children():
					if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D and ((cs as CollisionShape3D).shape as BoxShape3D).size.y > 60.0:
						box = ((cs as CollisionShape3D).shape as BoxShape3D).size
			if box != Vector3.ZERO:
				if wall_t == 0:
					wall_t = Time.get_ticks_msec()
					walls.append([roundi(ridden), "(%d,%d)" % [at.x, at.y], "%d x %d m" % [box.x, box.z], 0])
				walls[-1][3] = Time.get_ticks_msec() - wall_t
			else:
				wall_t = 0
		hp_low = minf(hp_low, float(a.hp))
		for f: Dictionary in p.foes():
			var fk := str(f.get("id", f.get("name", "?")))
			if not foes_seen.has(fk):
				foes_seen[fk] = [roundi(ridden), p.clock_str(), str(f.get("name", f.get("kind", "?"))), snappedf(float(f.get("d", f.get("dist", -1.0))), 1.0)]
				print("[ride] A FOE %s" % str(foes_seen[fk]))
		# what lies by the way
		var near := false
		if vp != null:
			for pl: Dictionary in vp.plan_list + vp.nest_list:
				var d := Vector2((pl.pos as Vector3).x, (pl.pos as Vector3).z).distance_to(at)
				if d < 60.0:
					near = true
				if d < 150.0:
					var k := String(pl.id)
					if not passed.has(k) or d < float(passed[k][0]):
						passed[k] = [snappedf(d, 1.0), roundi(ridden), str(pl.get("poi", pl.get("kind", "?")))]
		if rl != null:
			for q: Dictionary in rl.near():
				if (q["pos"] as Vector3).distance_to(a.global_position) < 30.0:
					near = true
					if not met.has(String(q["sid"])):
						met[String(q["sid"])] = [roundi(ridden), String(q["kind"])]
		if near or p.v.world.hamlet_containing(a.global_position) >= 0:
			if ridden - empty_from > 250.0:
				bare.append([roundi(ridden - empty_from), roundi(empty_from), roundi(ridden)])
			empty_from = ridden
		if ridden - mark >= 100.0:
			var el := (Time.get_ticks_msec() - mark_t) / 1000.0
			var ld := land_at(at.x, at.y)
			lands.append(ld)
			print("[ride] %5d m %s (%d,%d) %s | %.1f m/s, worst frame %d ms | y %.1f ground %.1f | mounted %s hp %s | %s" % [roundi(ridden), p.clock_str(), at.x, at.y, ld, (ridden - mark) / el, worst, a.global_position.y, p.v.world.ground_y_at(at.x, at.y), str(m.is_mounted(0)), str(p.state().hp), p.place()])
			mark = ridden
			mark_t = Time.get_ticks_msec()
			worst = 0.0
		# stuck: the road's next point no nearer for five seconds while nothing holds him
		if i > best_i or p.v.world.is_held(a):
			best_i = i
			best_t = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - best_t > (60000 if wall_t > 0 else 5000):
			var why := p._what_blocks(Vector3(pts[i].x, 0, pts[i].y))
			var modal := p.v._is_any_modal_open()
			stucks.append([roundi(ridden), "(%.1f,%.1f,%.1f)" % [at.x, a.global_position.y, at.y], land_at(at.x, at.y), "a page: %s %s" % [p.panel(), p.card_text().left(160)] if modal else why])
			print("[ride] STOPPED at %s" % str(stucks[-1]))
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
			if modal:
				await p.close_all()
			else:
				i = mini(i + 6, pts.size() - 1)                     # HARNESS: twelve metres on
				p.v.world.teleport_player(a, Vector3(pts[i].x, p.v.world.ground_y_at(pts[i].x, pts[i].y) + 0.1, pts[i].y))
				await p.frames(3)
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
			best_t = Time.get_ticks_msec()
			last = a.global_position
			last_t = Time.get_ticks_usec()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	print("[ride] %d m in %.0f s" % [roundi(ridden), (Time.get_ticks_msec() - t0) / 1000.0])


func report(what: String) -> void:
	print("[ride] ==== %s, at %s %s" % [what, p.place(), p.clock_str()])
	print("[ride] stopped %d times: %s" % [stucks.size(), JSON.stringify(stucks)])
	slow.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("[ride] frames over 100 ms: %d, the worst %s; held by the world %d ms in all" % [slow.size(), JSON.stringify(slow.slice(0, 12)), held_ms])
	print("[ride] held %d times: %s" % [holds.size(), JSON.stringify(holds.map(func(h: Array) -> Array: return h.slice(0, 3)))])
	print("[ride] UNSEEN WALLS within 12 m before him %d: %s" % [walls.size(), JSON.stringify(walls)])
	print("[ride] foes seen %d: %s; his health at the lowest %.0f" % [foes_seen.size(), JSON.stringify(foes_seen.values()), hp_low])
	print("[ride] met on the road %d: %s" % [met.size(), JSON.stringify(met.values())])
	print("[ride] places within 150 m %d: %s" % [passed.size(), JSON.stringify(passed)])
	print("[ride] bare stretches over 250 m: %s" % JSON.stringify(bare))
	print("[ride] words on the HUD: %s" % JSON.stringify(words))
	print("[ride] notices %s" % JSON.stringify(p.toasts).left(4000))
	print("[ride] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
