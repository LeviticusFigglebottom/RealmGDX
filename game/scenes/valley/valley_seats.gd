class_name ValleySeats
extends RefCounted
## The sit key by a bench (AUDIT_13 row 12): where a place on one is free and within reach he sits down on it, looking the way it
## looks (the table), and the HUD says so; anywhere else he sits on the ground as ever. One rule for the Flagon's hall, the benches out
## in Belorgard (BelorgardPlaces.seats) and the village inns (TownEvening's room). What sitting is: RigActor.take_seat, BenchSeat.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const REACH_M := 1.35              # from him to the middle of the place
const LAP_M := 0.55                # nearer than this to a place somebody has it
const COMES_M := 2.0               # whoever has it bespoken and is nearer than this is as good as on it
const LOW_M := 0.28
const HIGH_M := 0.62

static var planted := false        # a planted fault (test_sit_by_key): no bench is offered


## Every place there is about `p`: [{id, x, z, yaw, held (by somebody who is on it or all but)}].
static func about(lv: Node, p: Vector3) -> Array:
	var out: Array = []
	var me := "player:%d" % int(lv.get(&"local_slot"))
	var ai := lv.get(&"ai_director") as AiDirector
	var res: ValleyResidents = ai.residents if ai != null and is_instance_valid(ai) else null
	if res != null and res.places != null:
		for sid: String in res.places.seats:
			var s: Dictionary = res.places.seats[sid]
			var at: Vector2 = s["pos"]
			if at.distance_to(Vector2(p.x, p.z)) > REACH_M:
				continue
			var held := false
			var who := String(s["holder"])
			if who != "" and who != me:
				var a := res.agent(who)
				held = a == null or a.seated or Vector2(a.pos.x, a.pos.z).distance_to(at) < COMES_M
			for b: ValleyResidents.Agent in res.agents:
				held = held or b.phase == ValleyResidents.PH_AT and absf(b.pos.y - p.y) < 1.2 and Vector2(b.pos.x, b.pos.z).distance_to(at) < LAP_M
			out.append({"id": sid, "x": at.x, "z": at.y, "yaw": float(s["yaw"]), "held": held})
	var ev := evening(lv)
	if ev != null and not ev.room.is_empty() and absf(float(ev.room["floor"]) - p.y) < 0.6:
		var seats: Array = ev.room.get("seats", [])
		for i in seats.size():
			var q: Vector3 = seats[i]["at"]
			if Vector2(q.x - p.x, q.z - p.z).length() > REACH_M:
				continue
			var has := false
			for w: Dictionary in ev.seated.values():
				has = has or Vector2((w["pos"] as Vector3).x - q.x, (w["pos"] as Vector3).z - q.z).length() < LAP_M
			out.append({"id": "inn:%d" % i, "x": q.x, "z": q.z, "yaw": float(seats[i]["yaw"]), "held": has, "h": float(seats[i]["h"])})
	return out


static func evening(lv: Node) -> TownEvening:
	var life := ValleyLife.of(lv)
	var tl := (life.provider("townlife") if life != null else null) as TownLife
	return tl.handlers.get(TownEvening.PART) as TownEvening if tl != null else null


## The free place he would sit down on now: {id, at (as take_seat wants it), yaw, floor}, or {}.
static func near(lv: Node) -> Dictionary:
	var a := lv.get(&"player_actor") as RigActor
	if planted or a == null or not a.is_inside_tree() or a.bench != null or a.sitting != &"" or a.is_down() or a.yielded or a.is_riding() or a.is_swimming or not a.is_on_floor() \
			or bool(lv.get(&"_in_dungeon")):
		return {}
	var p := a.global_position
	var rows := about(lv, p).filter(func(r: Dictionary) -> bool: return not r["held"])
	var eyes := KeyChoice.look_in(lv, a)
	var look := Vector2(eyes.x, eyes.z)
	var cost := func(r: Dictionary) -> float:          # the nearest; of two as near the one he looks at
		var to := Vector2(float(r["x"]) - p.x, float(r["z"]) - p.z)
		return to.length() - 0.35 * look.dot(to.normalized())
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return cost.call(x) < cost.call(y))
	for r: Dictionary in rows:
		var got := _measured(a, r)
		if not got.is_empty():
			return got
	return {}


## The bench as it stands there: its top, the floor before it, nobody on it and nothing between him and it.
static func _measured(a: RigActor, r: Dictionary) -> Dictionary:
	var space := a.get_world_3d().direct_space_state
	var y := a.global_position.y
	var c := Vector3(float(r["x"]), y, float(r["z"]))
	var fwd := Vector3(sin(float(r["yaw"])), 0.0, cos(float(r["yaw"])))
	var down := func(p: Vector3, from: float) -> float:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, from, 0.0), p - Vector3(0.0, 0.5, 0.0), 1))
		return (hit["position"] as Vector3).y if not hit.is_empty() else NAN
	var before: float = down.call(c + fwd * 0.4, 0.3)
	var floor_y := before if is_finite(before) and absf(before - y) < 0.3 else y
	var top: float = down.call(c, 1.1)
	if not is_finite(top) or top - floor_y < LOW_M:          # (AiProps sets the plank 3 voxels behind the place: its front edge is at the place itself)
		top = down.call(c - fwd * 0.12, 1.1)
	if not is_finite(top) or top - floor_y < LOW_M or top - floor_y > HIGH_M:
		return {}
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = RigActor.ACTOR_LAYER
	q.exclude = [a.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, Vector3(c.x, top + 0.45, c.z))
	if not space.intersect_shape(q, 1).is_empty():
		return {}
	var wall := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0.0, 1.3, 0.0), Vector3(c.x, floor_y + 1.3, c.z), 1)
	if not space.intersect_ray(wall).is_empty():
		return {}
	return {"id": r["id"], "at": Vector3(c.x, top - InnRoom.BENCH_M, c.z), "yaw": float(r["yaw"]), "floor": floor_y}


## The sit key. True: he goes to a bench.
static func sit(lv: Node) -> bool:
	var s := near(lv)
	return not s.is_empty() and (lv.get(&"player_actor") as RigActor).take_seat(s["at"], s["yaw"], s["floor"])


## The HUD's words with the sit key's beside them, as long as that key does something about a bench.
static func with_seat(lv: Node, words: String) -> String:
	var w := key_words(lv)
	if w == "":
		return words
	return w if words == "" else words + "   " + w


## The sit key's own words by a bench or on one; "" elsewhere.
static func key_words(lv: Node) -> String:
	var a := lv.get(&"player_actor") as RigActor
	if a != null and a.on_seat() and a.bench.phase != BenchSeat.UP:
		return "[@sit] " + ScreenWords.w("valley.seat.up")
	return "[@sit] " + ScreenWords.w("valley.seat.down") if not near(lv).is_empty() else ""
