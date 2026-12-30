extends SceneTree
## The Flagon's hall at its fullest, on three seeds: two places at the tables are kept for the player ("keep" in belorgard_places.json).
##   SF1  at 19:30 at least two places at the tables are free, nobody sits or stands within 0.7 m of a kept one
##   SF2  from in front of the bar and from inside the door he can walk up to one of them, is told "Sit down", and the key sets him there
##   SF3  who stands for want of a place stands 0.9 m clear of the way in, of the place before the bar, and of every other who stands
##   SF4  planted: the marks taken off, the house fills up and he is offered nothing at the tables
##   godot --headless --path game --script res://scenes/valley/tests/test_sit_full_house.gd -- [seeds=1,2,11]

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


func _open(sd: int, marks: bool) -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.enable_autosave = false
	v.autosave_root = "user://sf_saves"
	v.prefs_dir = "user://sf_prefs"
	v.apply_session_config({"seed": sd})
	root.add_child(v)
	await _ticks(120)
	a = v.player_actor
	places = v.ai_director.places
	if not marks:
		for sid: String in places.seats:
			(places.seats[sid] as Dictionary).erase("keep")
	v.ai_director.set_hour(16.0)
	await _ticks(30)
	v.ai_director.set_hour(19.5)
	await _ticks(60 * 20)


func _shut() -> void:
	v.queue_free()
	v = null
	await _ticks(10)


func _tables() -> Array:                    # the places at the tables, not those on the settle by the fire
	return (places.seat_order["inn_tables"] as Array).filter(func(s: String) -> bool: return not s in ["table_12", "table_13"])


func _free() -> Array:
	return _tables().filter(func(s: String) -> bool: return String(places.seats[s]["holder"]) == "")


## By the keys, as a player goes: towards it, stepping aside when something holds him.
func _walk(to: Vector2, s: float) -> float:
	var last := INF
	var side := 1.0
	Input.action_press(&"move_forward")
	for i in roundi(s * 60.0):
		var way := to - Vector2(a.global_position.x, a.global_position.z)
		if way.length() < 0.75 or String(ValleySeats.near(v).get("id", "")) in _free():
			break
		if i % 30 == 29:
			if last - way.length() < 0.15:
				side = -side
				v.player_ctrl.cam_yaw = atan2(way.x, way.y) + PI + side * 1.2
				await _ticks(35)
			last = way.length()
		v.player_ctrl.cam_yaw = atan2(way.x, way.y) + PI
		await physics_frame
	Input.action_release(&"move_forward")
	await _ticks(20)
	return Vector2(a.global_position.x - to.x, a.global_position.z - to.y).length()


func _run() -> void:
	var seeds := PackedStringArray(["1", "2", "11"])
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seeds="):
			seeds = s.substr(6).split(",")
	for sd: String in seeds:
		await _open(int(sd), true)
		var res := v.ai_director.residents
		var free := _free()
		var kept := _tables().filter(func(s: String) -> bool: return bool((places.seats[s] as Dictionary).get("keep", false)))
		var close := []
		var stand: Array[Vector2] = []
		var who := []
		for g: ValleyResidents.Agent in res.agents:
			var p := Vector2(g.pos.x, g.pos.z)
			for k: String in kept:
				if p.distance_to(places.seats[k]["pos"]) < 0.7:
					close.append("%s %s %.2f" % [g.key, k, p.distance_to(places.seats[k]["pos"])])
			if g.zone == "inn_tables" and g.seat_id == "" and g.phase == ValleyResidents.PH_AT:
				stand.append(p)
				who.append(g.key)
		_ok("SF1", free.size() >= 2 and kept.size() == 2 and close.is_empty(), "seed %s, 19:30: free %s, kept %s; near them %s" % [sd, free, kept, close])
		var bad := []
		var way_in := [places.anchor("inn_bar", "door"), places.anchor("inn_bar", "door") + Vector2(0, -1.4), places.anchor("inn_bar", "bar") + Vector2(-1.9, 0)]
		for i in stand.size():
			for w: Vector2 in way_in:
				if stand[i].distance_to(w) < 0.9:
					bad.append("%s %.2f m from %s" % [who[i], stand[i].distance_to(w), w])
			for j in i:
				if stand[i].distance_to(stand[j]) < 0.6:
					bad.append("%s and %s %.2f m" % [who[i], who[j], stand[i].distance_to(stand[j])])
		_ok("SF3", bad.is_empty(), "seed %s: %d stand (%s); in the way: %s" % [sd, stand.size(), who, bad])
		for from: Array in [["the door", way_in[1]], ["the bar", way_in[2]]]:
			var said := ""
			var sat := false
			var left := INF
			for k: String in free:
				if sat:
					break
				v.world.teleport_player(a, Vector3(from[1].x, places.ground_y(from[1]) + 0.05, from[1].y))
				await _ticks(20)
				left = await _walk(places.seats[k]["pos"], 12.0)
				said = v.interact_prompt()
				for down: bool in [true, false]:
					var e := InputEventAction.new()
					e.action = &"sit"
					e.pressed = down
					Input.parse_input_event(e)
					await _ticks(4)
				for _i in 360:
					await physics_frame
					if a.bench != null and a.bench.phase == BenchSeat.SITS:
						sat = said.contains("[@sit]")
						break
			_ok("SF2", sat, "seed %s, from %s: '%s', %.2f m from the place when he stopped, sits %s" % [sd, from[0], said, left, sat])
			a.leave_seat()
			await _ticks(150)
		await _shut()
	await _open(int(seeds[0]), false)
	var left2 := _free()
	_ok("SF4", left2.is_empty(), "planted, seed %s: free %s" % [seeds[0], left2])
	print("SIT FULL HOUSE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))
