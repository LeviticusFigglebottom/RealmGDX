extends "res://scenes/valley/n/tests/test_n_evening_e2e.gd"
## The sit key in the village inns (ValleySeats): the room is read from the house's own walls (InnRoom), and so are its places.
##   SI1  in the first two inns of the near country, at ten in the morning: at every place he can stand by he is told "Sit down", the key sets
##        him there and the key gets him up, clear of the furniture
##   SI2  at eight in the evening: a guest's place is not offered, and nobody comes to sit where he sits
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/n/tests/test_sit_in_inns.gd


func _run() -> void:
	D = TD.new(self, "sit_inns")
	var j := await LJ.begin(self, "sit_inns", "old_empire", 1)
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("SI0", false, "New Journey lays the country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	_take()
	var inns: Array = v.world.region.design.settlement_recs.filter(func(r: Dictionary) -> bool:
		return int(r["settlement_id"]) != 0 and (r["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "inn"))
	for rec: Dictionary in inns.slice(0, 2):
		if not await go(rec):
			_ok("SI1", false, "%s: its inn is there" % rec["name"])
			continue
		await hour_to(10.0)
		await _in(rec)
		await _all(rec)
		await hour_to(20.0)
		await _in(rec)
		await _evening_there(rec)
	await _end()


func _in(rec: Dictionary) -> void:
	var bz := biz_of(rec)
	var dr: Dictionary = town(rec).doors[String(bz["building_id"])]
	HomeVisits.set_down(v, dr["door"], dr["out_dir"], true)
	for _i in 900:
		await physics_frame
		if not ev.room.is_empty():
			break
	await D.frames(60)


## Held for some ticks of the body: by frames of the screen, of which there may be many or few to one tick, a press was lost.
func _sit_key() -> void:
	for down: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"sit", down))
		for _i in 4:
			await physics_frame


func _until(c: Callable, s: float) -> bool:
	for _i in roundi(s * 60.0):
		if bool(c.call()):
			return true
		await physics_frame
	return bool(c.call())


func _beside(at: Vector3) -> bool:
	var a := v.player_actor
	var stood := false
	for m: float in [0.85, 1.05, 1.2]:
		for k in 16:
			var o := Vector2.from_angle(k * TAU / 16.0) * m
			v.world.teleport_player(a, Vector3(at.x + o.x, float(ev.room["floor"]) + 0.05, at.z + o.y))
			for _i in 3:
				await physics_frame
			if BenchSeat.jammed(a) or absf(a.global_position.y - float(ev.room["floor"])) > 0.25:
				continue
			a.face_yaw = atan2(-o.x, -o.y)
			v.player_ctrl.cam_yaw = a.face_yaw + PI
			for _i in 20:
				await physics_frame
			if a.is_on_floor():
				stood = true
				if not ValleySeats.near(v).is_empty():
					return true
	return stood


func _all(rec: Dictionary) -> void:
	var a := v.player_actor
	var bad := []
	var none := 0
	var sat := 0
	var seats: Array = ev.room.get("seats", [])
	for i in seats.size():
		if not await _beside(seats[i]["at"]):
			none += 1
			continue
		var words := v.interact_prompt()
		var meant := ValleySeats.near(v)
		if meant.is_empty():
			bad.append("%d: '%s' %s" % [i, words, ValleySeats.about(v, a.global_position)])
			continue
		await _sit_key()
		var on := await _until(func() -> bool: return a.bench != null and a.bench.phase == BenchSeat.SITS, 6.0)
		var off := Vector2(a.global_position.x - (meant["at"] as Vector3).x, a.global_position.z - (meant["at"] as Vector3).z).length()
		await _sit_key()
		var up := await _until(func() -> bool: return a.bench == null, 5.0)
		var how := "" if up else "phase %d, sitting '%s', walks %s, struck %s" % [a.bench.phase, a.sitting, a.move_dir, a.last_hit.size()]
		for _i in 20:
			await physics_frame
		if on and off < 0.02 and up and words.contains("[@sit]") and not BenchSeat.jammed(a):
			sat += 1
		else:
			bad.append("%d: on %s, %.2f off, up %s, jammed %s, %s, '%s'" % [i, on, off, up, BenchSeat.jammed(a), how, words])
	_ok("SI1", bad.is_empty() and (sat > 0 or seats.is_empty()), "%s: sat at %d of %d places, no room beside %d" % [rec["name"], sat, seats.size(), none], "; ".join(PackedStringArray(bad)))


func _evening_there(rec: Dictionary) -> void:
	var a := v.player_actor
	var seats: Array = ev.room.get("seats", [])
	var lap := []
	var guests := 0
	var gone := 0
	for key: String in ev.seated.keys():
		var w: Dictionary = ev.seated.get(key, {})
		if w.is_empty() or not bool(w["sit"]):
			continue
		guests += 1
		if await _beside(w["pos"]):
			var n := ValleySeats.near(v)
			if not is_same(ev.seated.get(key, {}), w):      # he has gone home meanwhile, or the room was laid anew: no lap there any more
				print("NOTE %s went while the hero came up" % w["name"])
				gone += 1
				continue
			if not n.is_empty() and Vector2((n["at"] as Vector3).x - (w["pos"] as Vector3).x, (n["at"] as Vector3).z - (w["pos"] as Vector3).z).length() < 0.5:
				lap.append(w["name"])
	var on := false
	for i in seats.size():
		if on or not await _beside(seats[i]["at"]) or ValleySeats.near(v).is_empty():
			continue
		await _sit_key()
		on = await _until(func() -> bool: return a.bench != null and a.bench.phase == BenchSeat.SITS, 6.0)
	var here := a.global_position
	ev._clear()                                  # everybody is given a place anew while he sits there
	await D.frames(120)
	var near := INF
	for w: Dictionary in ev.seated.values():
		near = minf(near, Vector2((w["pos"] as Vector3).x - here.x, (w["pos"] as Vector3).z - here.z).length())
	_ok("SI2", lap.is_empty() and guests > gone and (seats.size() < 2 or on and near > 0.6), "%s: %d guests sit, %d of them went, none is sat on; the nearest to him %.2f m" % [rec["name"], guests, gone, near], str(lap))
	await _sit_key()
	await _until(func() -> bool: return a.bench == null, 5.0)
