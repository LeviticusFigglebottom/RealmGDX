extends SceneTree
## The sit key by a bench (ValleySeats, AUDIT_13 row 12). In the Flagon it set him on the bare floor beside the bench the guests sit on.
##   SK1  at every free place of the hall he can stand by, the HUD says "Sit down", the key sets him on it, facing the table; the key again
##        and he stands, clear of all furniture
##   SK2  he sits in nobody's lap: a place somebody has is not offered; and while he sits nobody takes his
##   SK3  a step gets him up, a blow does, a surrender does, and so does being led off (set down elsewhere)
##   SK4  away from any bench: no such words, and the key sets him on the ground as ever
##   SK5  a bench out in the town
##   SK6  planted: no bench is offered, and he sits on the floor beside it
##   godot --headless --path game --script res://scenes/valley/tests/test_sit_by_key.gd

var fails := 0
var v: LivingValley
var a: RigActor
var places: BelorgardPlaces


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


func _key(act: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = act
		e.pressed = down
		Input.parse_input_event(e)
		await _ticks(4)


func _until(c: Callable, s: float) -> bool:
	for _i in roundi(s * 60.0):
		if bool(c.call()):
			return true
		await physics_frame
	return bool(c.call())


## He is put beside the place where a man has room, and looks at it. False: there is nowhere.
func _beside(s: Dictionary, any := false) -> bool:
	var stood := false
	var at: Vector2 = s["pos"]
	var y := places.ground_y(at)
	for m: float in [0.85, 1.05, 1.2]:
		for k in 16:
			var o := Vector2.from_angle(k * TAU / 16.0) * m
			var p := Vector3(at.x + o.x, y + 0.05, at.y + o.y)
			v.world.teleport_player(a, p)
			await _ticks(3)
			if BenchSeat.jammed(a) or absf(a.global_position.y - y) > 0.25:
				continue
			a.face_yaw = atan2(-o.x, -o.y)
			v.player_ctrl.cam_yaw = a.face_yaw + PI
			await _ticks(20)
			if a.is_on_floor() and Vector2(a.global_position.x - at.x, a.global_position.z - at.y).length() < ValleySeats.REACH_M:
				stood = true
				if any or not ValleySeats.near(v).is_empty():      # (behind the settle's back none is in reach)
					return true
	return stood


## What the seat's own measure sees there (for a red row).
func _why(s: Dictionary) -> String:
	var c := Vector3(s["pos"].x, a.global_position.y, s["pos"].y)
	var out := []
	for h: float in [1.1, 0.55]:
		var hit := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(0, h, 0), c - Vector3(0, 0.5, 0), 1))
		out.append("%.2f %s" % [(hit["position"] as Vector3).y - c.y, (hit["collider"] as Node).name] if not hit.is_empty() else "nothing")
	return "from %.1f and %.2f m down: %s; he: sitting '%s', yielded %s, floor %s, holder '%s', about %s" % [1.1, 0.55, out, a.sitting, a.yielded, a.is_on_floor(), s["holder"], ValleySeats.about(v, a.global_position)]


func _off() -> bool:
	return await _until(func() -> bool: return a.bench == null and a.sitting == &"", 5.0)


func _run() -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.enable_autosave = false
	v.autosave_root = "user://sk_saves"
	v.prefs_dir = "user://sk_prefs"
	v.apply_session_config({"seed": 11})
	root.add_child(v)
	await _ticks(120)
	a = v.player_actor
	places = v.ai_director.places
	v.ai_director.set_hour(10.0)
	await _ticks(60)
	var sit_words := ValleySeats.ScreenWords.w("valley.seat.down")
	var ids: Array = places.seat_order["inn_tables"]
	var sat := []
	var bad := []
	var none := []
	var over := 0.0
	for sid: String in ids:
		var s: Dictionary = places.seats[sid]
		if String(s["holder"]) != "":
			continue
		if not await _beside(s):
			none.append(sid)
			continue
		var words := v.interact_prompt()
		var meant := ValleySeats.near(v)
		v.hud.ask_prompt_now()
		if meant.is_empty() or not words.contains("[@sit]") or not v.hud.words_shown().contains(sit_words):      # (and on the screen itself, whoever else has words there)
			bad.append("%s: on the screen '%s'" % [sid, v.hud.words_shown()])
			bad.append("%s: '%s', from %s" % [sid, words, _why(s)])
			continue
		var t: Dictionary = places.seats[meant["id"]]        # (of two side by side it may be the other)
		await _key(&"sit")
		var on := await _until(func() -> bool: return a.bench != null and a.bench.phase == BenchSeat.SITS, 6.0)
		await _ticks(10)
		var near := INF
		for tb: Dictionary in places.zones["inn_tables"]["tables"]:
			var to := (tb["pos"] as Vector2) - (t["pos"] as Vector2)
			var fwd := Vector2(sin(a.rotation.y), cos(a.rotation.y))
			near = minf(near, to.dot(fwd) if to.dot(fwd) > 0.0 else INF)
		var off := Vector2(a.global_position.x - t["pos"].x, a.global_position.z - t["pos"].y).length()
		var turned := absf(angle_difference(a.rotation.y, float(t["yaw"])))
		over = maxf(over, off)
		var his := String(t["holder"]) == "player:%d" % v.local_slot
		var up_words := v.interact_prompt()
		await _key(&"sit")
		var up := await _off()
		await _ticks(20)
		if on and off < 0.02 and turned < 0.05 and (near < 1.3 or sid in ["table_12", "table_13"]) and his and up_words.contains("[@sit]") and up and not BenchSeat.jammed(a) and a.is_on_floor():
			sat.append(sid)
		else:
			bad.append("%s: on %s, %.2f m off, turned %.2f, the table %.2f m before him, his %s, '%s', up %s, jammed %s" % [sid, on, off, turned, near, his, up_words, up, BenchSeat.jammed(a)])
	_ok("SK1", bad.is_empty() and sat.size() >= 6, "%d of %d places: sat, faced the table, stood up clear; no room beside %s; wrong: %s" % [sat.size(), ids.size(), none, bad])
	# SK3
	var sid0: String = sat[0] if not sat.is_empty() else ids[0]
	for how: String in ["a step", "a blow", "a surrender", "led off"]:
		await _beside(places.seats[sid0])
		await _key(&"sit")
		var on := await _until(func() -> bool: return a.bench != null and a.bench.phase == BenchSeat.SITS, 6.0)
		match how:
			"a step":
				Input.action_press(&"move_forward")
				await _ticks(90)
				Input.action_release(&"move_forward")
			"a blow":
				a.receive_hit({kind = &"swing", push = Vector3(0, 0, -1), damage = 4.0, dir = Vector3(1, 0, 0), heavy = false, knock = 1.0, swing = 1, zone = &"torso", dtype = "cut", point = a.global_position + Vector3.UP, attacker = null, attacker_id = 0, target = a, target_id = a.actor_id})
			"a surrender":
				a.command(&"yield", {})
			"led off":
				var y := places.ground_y(Vector2(0, 12))
				v.world.teleport_player(a, Vector3(0, y + 0.1, 12))
		var up := await _until(func() -> bool: return a.bench == null and a.sitting == &"", 5.0)
		await _ticks(30)
		_ok("SK3", on and up and not BenchSeat.jammed(a), "%s gets him up: sat %s, up %s, at %s" % [how, on, up, a.global_position.snappedf(0.1)])
		if a.yielded:
			a.command(&"yield", {"rise": true})
			await _ticks(60)
	# SK4
	v.world.teleport_player(a, Vector3(0, places.ground_y(Vector2(0, 12)) + 0.1, 12))
	await _ticks(40)
	var w0 := v.interact_prompt()
	await _key(&"sit")
	await _ticks(20)
	_ok("SK4", not w0.contains("[@sit]") and a.sitting == &"sit_ground" and a.bench == null, "out on the square: '%s', he sits '%s'" % [w0, a.sitting])
	await _key(&"sit")
	await _ticks(60)
	print("      up from the ground: '%s'" % a.sitting)
	# SK5
	if v.ai_director.residents._furniture == null:          # (without a window the town's own benches are not set out)
		v.ai_director.residents._build_furniture()
		await _ticks(3)
	var out := []
	for sid: String in places.seats:
		var s: Dictionary = places.seats[sid]
		if String(s["zone"]) in ["inn_tables", "inn_bar"] or String(s["holder"]) != "" or out.size() >= 4 or not await _beside(s):
			continue
		var why := _why(s)
		await _key(&"sit")
		var on := await _until(func() -> bool: return a.bench != null and a.bench.phase == BenchSeat.SITS, 6.0)
		out.append(("%s %s" % [why, sid] if not on else sid) + (" sat" if on else " NOT"))
		await _key(&"sit")
		await _off()
	_ok("SK5", out.size() >= 2 and out.all(func(x: String) -> bool: return x.ends_with("sat")), "benches in the town: %s" % [out])
	# SK2: the evening, with guests
	v.ai_director.set_hour(20.0)
	await _ticks(60 * 25)
	var held := []
	var lap := []
	for sid: String in ids:
		var s: Dictionary = places.seats[sid]
		var g := v.ai_director.residents.agent(String(s["holder"]))
		if g == null or not g.seated:
			continue
		held.append(sid)
		if await _beside(s) and String(ValleySeats.near(v).get("id", "")) == sid:
			lap.append(sid)
	_ok("SK2", held.size() >= 2 and lap.is_empty(), "%d guests sit in the hall; offered in a lap: %s" % [held.size(), lap])
	var mine := ""
	if held.size() == ids.size():                  # a full house: one goes home
		var gone := v.ai_director.residents.agent(String(places.seats[held[0]]["holder"]))
		places.release_seat(gone.key)
		gone.seat_id = ""
		v.ai_director.residents.agents.erase(gone)
	for sid: String in ids:
		if mine == "" and String(places.seats[sid]["holder"]) == "" and await _beside(places.seats[sid]):
			await _key(&"sit")
			if await _until(func() -> bool: return a.bench != null and a.bench.phase == BenchSeat.SITS, 6.0):
				for q: String in ids:
					if Vector2(a.global_position.x, a.global_position.z).distance_to(places.seats[q]["pos"]) < 0.1:
						mine = q
	var near2 := INF
	for _k in 60 * 30:
		await physics_frame
		for g: ValleyResidents.Agent in v.ai_director.residents.agents:
			if g.phase == ValleyResidents.PH_AT and mine != "":
				near2 = minf(near2, Vector2(g.pos.x - a.global_position.x, g.pos.z - a.global_position.z).length())
	_ok("SK2", mine != "" and String(places.seats[mine]["holder"]) == "player:%d" % v.local_slot and near2 > 0.45 and places.double_booked() == 0, "half a minute among them on '%s': the nearest who stays somewhere is %.2f m off" % [mine, near2])
	await _key(&"sit")
	await _off()
	# SK6
	ValleySeats.planted = true
	v.ai_director.set_hour(10.0)
	await _ticks(60)
	await _beside(places.seats[sid0], true)
	var w1 := v.interact_prompt()
	await _key(&"sit")
	await _ticks(60)
	_ok("SK6", not w1.contains("[@sit]") and a.bench == null and a.sitting == &"sit_ground", "planted: '%s', he sits '%s' on the floor" % [w1, a.sitting])
	ValleySeats.planted = false
	print("SIT BY KEY: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))
