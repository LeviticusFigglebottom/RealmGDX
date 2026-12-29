extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_9: everybody the player can see, wherever they belong: Belorgard's people, the residents of the country's settlements
## (SettlementCrowd) and the parties on the roads (RoadLife). The older drivers knew only the first.


func folk_all() -> Array:
	var out: Array = p.v._deeds_presenter().observers().duplicate()
	var sc := SettlementTalk.crowd_of(p.v)
	if sc != null:
		for a: Variant in sc.drawn_agents():
			out.append({"id": "crowd:" + String(a.key), "name": "%s (%s, %s)" % [a.name, a.r.get("role", ""), a.age], "pos": a.pos})
	var rl := ValleyLife.of(p.v).provider("roadlife") as RoadLife
	if rl != null:
		for q: Dictionary in rl.near():
			out.append({"id": "road:" + String(q["sid"]), "name": "road %s" % String(q["kind"]), "pos": q["pos"]})
	var we := ValleyLife.of(p.v).provider("wild") as WildEncounters
	var e: Dictionary = we.live_of(0) if we != null else {}
	if not e.is_empty() and e.get("pos") is Vector3:                   # who waits for him by the way (cloud Y's walk-ins)
		out.append({"id": "wild:" + str(e.get("id", "")), "name": "walk-in %s" % e.get("kind", "?"), "pos": e["pos"]})
	return out


func where_now(id: String) -> Vector3:
	for o: Dictionary in folk_all():
		if str(o.id) == id:
			return o.pos
	return Vector3.INF


# ------------------------------------------------------------------ AUDIT_10: the way by the country's roads (after MQ's hamlet_play_lib)
var roads: AStar2D = null
var road_n := 0
var way_stops: Array = []          # what stood in his way: [clock, place, x, z, what]


func _lay_roads() -> void:
	roads = AStar2D.new()
	var d: RegionDesign = p.v.world.region.design
	var ends: Array = []
	var ways: Array = d.road_splines.values()
	for poly: PackedVector2Array in d.road_splines.values():
		road_n += poly.size()
	for rec: Dictionary in d.settlement_recs:
		for st: Dictionary in rec["streets"]:
			ways.append(st["points"])
	var n := 0
	for poly: PackedVector2Array in ways:
		for i in poly.size():
			roads.add_point(n, poly[i])
			if i > 0:
				roads.connect_points(n - 1, n)
			if i == 0 or i == poly.size() - 1:
				ends.append(n)
			n += 1
	for a: int in ends:
		var pa := roads.get_point_position(a)
		roads.set_point_disabled(a, true)
		for b: int in ends:
			if b != a and roads.get_point_position(b).distance_to(pa) < 14.0:
				roads.connect_points(a, b)
		var c := roads.get_closest_point(pa)
		roads.set_point_disabled(a, false)
		if c >= 0 and roads.get_point_position(c).distance_to(pa) < 25.0:
			roads.connect_points(a, c)


## To `to` by the roads, then straight. `each` is called after every leg (a look round). The metres left.
func travel(to: Vector3, stop := 2.0, max_s := 600.0, each := Callable()) -> float:
	var me := p.v.player_actor.global_position
	var pts: Array[Vector2] = []
	var goal2 := Vector2(to.x, to.z)
	if p.v.world.region != null and Vector2(me.x, me.z).distance_to(goal2) > 60.0:
		if roads == null:
			_lay_roads()
		var a := roads.get_closest_point(Vector2(me.x, me.z))
		var b := roads.get_closest_point(goal2)
		var path := roads.get_point_path(a, b)
		if path.is_empty():
			for i in range(road_n, roads.get_point_count()):
				roads.set_point_disabled(i, true)
			path = roads.get_point_path(roads.get_closest_point(Vector2(me.x, me.z)), roads.get_closest_point(goal2))
			for i in range(road_n, roads.get_point_count()):
				roads.set_point_disabled(i, false)
		var last := Vector2.INF
		for q: Vector2 in path:
			if last == Vector2.INF or q.distance_to(last) >= 12.0:
				pts.append(q)
				last = q
		while pts.size() > 1 and pts[0].distance_to(Vector2(me.x, me.z)) + pts[0].distance_to(pts[1]) > Vector2(me.x, me.z).distance_to(pts[1]) * 1.4:
			pts.pop_front()
	var t0_ := Time.get_ticks_msec()
	for q: Vector2 in pts:
		await _road_leg(Vector3(q.x, 0, q.y), 4.0, t0_, max_s)
		if each.is_valid():
			await each.call()
		if p.v.player_actor.is_down():
			return INF
	return await _road_leg(to, stop, t0_, max_s)


func _road_leg(to: Vector3, stop: float, t0_: int, max_s: float) -> float:
	var left := INF
	for _i in 5:
		if Time.get_ticks_msec() - t0_ > int(max_s * 1000.0) or p.v.player_actor.is_down():
			break
		left = await p.walk_keys(to, stop, 30.0, true)
		if left <= stop + 0.5:
			break
		if p.v._is_any_modal_open():
			way_stops.append([p.clock_str(), p.place(), "PAGE " + p.panel()])
			print("[way] %s | %s | a page opens on the way: %s | %s" % [p.clock_str(), p.place(), p.panel(), " | ".join(on_screen()).left(600)])
			await p.close_all()
		elif p.v.world.is_held(p.v.player_actor):
			await p.idle(1.0)
		else:
			var h := p.v.player_actor.global_position
			way_stops.append([p.clock_str(), p.place(), roundi(h.x), roundi(h.z), p._what_blocks(to)])
			print("[way] %s | %s | STOPPED at (%d, %d), %.0f m short: %s" % [p.clock_str(), p.place(), h.x, h.z, left, p._what_blocks(to)])
			left = await p.seek(to, stop, 25.0)
			if left <= stop + 0.5:
				break
			if _i >= 1:                      # HARNESS, counted in way_stops: twice round it by keys, then set past it
				if ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(to.x, to.z)):
					await p._step_to(to, stop)
				else:
					p.v.world.teleport_player(p.v.player_actor, Vector3(to.x, p.v.world.ground_y_at(to.x, to.z) + 0.1, to.z))
					await p.frames(5)
				way_stops.append([p.clock_str(), p.place(), "HARNESS set him past it"])
				left = 0.0
				break
	return left
