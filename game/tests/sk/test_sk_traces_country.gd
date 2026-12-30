extends "res://tests/sk/test_sk_old_rites_country.gd"
## Cloud SK magic, what a spell leaves in the open country (docs/cloud/sk/reach/magic_traces.md), REALM_REGION=1, by his own keys.
## Set, said here: the seed; a staff bought with coin given him; Frost known and a Frost Dart written at the table; he is set down at each place;
## the sky is made dry or wet by hand; the clock is let run to the hour.
##   TC1  Flame into a meadow of the country burns the grass off: the ground is bare there (planted: in the rain it does not take)
##   TC1b two dozen long patches: each step works out one, and what the dearest cost
##   TC2  Frost on the country's own river: it bears him over deep water, and is kept as a ford
##   TC3  Flame by night on a high place's spot lights a watch-fire; its card said so before; by it he is warm (planted: Tide lights nothing)
##   TC4  an hour or two later people speak of all three, and an innkeeper tells him of one in words
##   TC5  quick save, quick load: the same rows, the same bare ground, the fire burns
##   TC6  days later the grass has grown again, the fire is out, and nobody speaks of them
##   TC7  no SCRIPT ERROR
## Run: godot --headless --path game --script res://tests/sk/test_sk_traces_country.gd   (some minutes, 4 GB)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_traces_country: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 8 else 0)


func _tr() -> SpellTraces:
	return SpellTraces.of(v)


func _of_kind(kind: String) -> Array:
	return _tr().rows().filter(func(r: Dictionary) -> bool: return String(r["kind"]) == kind)


func _set_down(p: Vector2) -> bool:
	LJ.stand(v, Vector3(p.x, 0.0, p.y))
	var ok := await _ground_in(Vector3(p.x, 0.0, p.y))
	LJ.stand(v, Vector3(p.x, 0.0, p.y))
	await J.frames(self, 10)
	return ok


func _level(p: Vector2, r: float) -> bool:
	var h: Vector2 = v.world.height_range_at(p.x, p.y, r, r)
	return h.y - h.x < 0.6


## A piece of open grass out in the country, level, away from water and roads.
func _meadow() -> Vector2:
	var play := v.world.region.design.playable()
	for ring in range(5, 14):
		for a in 24:
			var p := Vector2.from_angle(TAU * float(a) / 24.0) * float(ring) * 80.0
			if not play.has_point(p) or ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p):
				continue
			var ok := true
			for o: Vector2 in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
				ok = ok and v.world.ground_mat_at(p.x + o.x, p.y + o.y) == VoxelTerrainField.Mat.MEADOW
			if ok and _level(p, 6.0):
				return p
	return Vector2.INF


## A bank of the country's river: [where he stands, a point of deep water some metres before him].
func _bank() -> Array:
	var play := v.world.region.design.playable()
	for gz in range(-110, 111):
		for gx in range(-110, 111):
			var p := Vector2(gx, gz) * 8.0
			if not play.has_point(p) or ValleyLandscapeBuilder.WORLD_BOUNDS.grow(20.0).has_point(p) or not _deep(p):
				continue
			for a in 16:
				var d := Vector2.from_angle(TAU * float(a) / 16.0)
				for m in range(3, 10):
					var q := p + d * float(m)
					var wl := v.world.water_level_at(p.x, p.y)
					var g := float(v.world.ground_y_at(q.x, q.y))
					if g > wl + 0.1 and g < wl + 1.0 and _level(q + d, 0.8):
						return [q + d * 0.8, p]
	return []


func _deep(p: Vector2) -> bool:
	var y := v.world.query_water_y(Vector3(p.x, 0.0, p.y))
	return is_finite(y) and float(v.world.ground_y_at(p.x, p.y)) < y - 0.9


func _sky(state: String, bps: int) -> void:
	v.session.weather_sim.weather_state = state
	v.session.weather_sim.precipitation_bps = bps


func _bare_now(p: Vector3) -> bool:
	return _tr().burnt.has(Vector2i(floori(p.x * 4.0), floori(p.z * 4.0)))


func _plants_at(cols: Dictionary) -> int:
	var gc := v.world.ground_carpet
	var n := 0
	if not is_instance_valid(gc):
		return -1
	for ring: String in gc._cells:
		for c: Vector2i in gc._cells[ring]:
			for kind: String in gc._cells[ring][c]:
				var b: PackedFloat32Array = gc._cells[ring][c][kind]
				for o in range(0, b.size(), GroundCarpet.STRIDE):
					n += 1 if cols.has(Vector2i(floori(b[o + 3] * 4.0), floori(b[o + 11] * 4.0))) else 0
	return n


## He stands on the top of a high place, on what its body has built there; a level point three metres before him, INF for none.
func _on_top(id: String) -> Vector3:
	var top := SpellTraces.top_of(_pl(), _pl().plan_row(id))
	var f := SpellField.of(v)
	v.world.teleport_player(v.player_actor, top + Vector3.UP * 0.3)
	await J.frames(self, 30)
	for a in 16:
		var q := top + Vector3(3.0, 0.0, 0.0).rotated(Vector3.UP, TAU * float(a) / 16.0)
		var hit := f._wall(q + Vector3.UP * 1.0, q + Vector3.DOWN * 1.0)
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.9 and f._wall(top + Vector3.UP * 1.5, (hit["position"] as Vector3) + Vector3.UP * 0.15).is_empty():
			return hit["position"]
	return Vector3.INF


func _spell(at: Vector3, spell: String) -> Dictionary:
	J.fill(v)
	if not await J.staff(self, v) or not await J.ready(self, v, spell):
		return {"ok": false, "why": "no " + spell}
	await J.look(self, v, at)
	var r := await J.cast(self, v)
	await create_timer(1.8).timeout
	return r


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var p := QP.new(self, "sk_traces_country")
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5)
	v = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("TC0", false, "New Journey boots with the country on")
		await _end(p.j)
		return
	trap = p.trap
	v.enable_autosave = false
	slot = v.local_slot
	var c := ValleyMagicLife.craft(v)
	J.grant(v, 12, 200, ["cold"], [])
	c.buy_staff(slot, v.valley_gear.gear)
	await J.frames(self, 20)
	await J.write(self, v, [["cold", "bolt"]])
	await _until(11.0)

	# the meadow
	var m := _meadow()
	var there := m != Vector2.INF and await _set_down(m)
	var ahead := LJ.ground(v, Vector3(m.x, 0.0, m.y + 4.0))
	_sky("rain", 8000)
	await _spell(ahead, "Flame")
	var wet: Dictionary = _tr().last.duplicate(true)
	var planted := _of_kind("scorch").size()
	_sky("clear", 0)
	var r1 := await _spell(ahead, "Flame")
	await create_timer(1.5).timeout
	var row: Dictionary = _of_kind("scorch")[0] if not _of_kind("scorch").is_empty() else {}
	var o := SpellTraces.at(row) if not row.is_empty() else Vector2.INF
	_gate("TC1", there and planted == 0 and not row.is_empty() and o.distance_to(Vector2(ahead.x, ahead.z)) < 2.5 and _bare_now(Vector3(o.x, 0.0, o.y)) and _tr().burnt.size() > 20 and _plants_at(_tr().burnt) <= 0,
		"Flame burns the grass of a meadow", "at %s there %s; in the rain %s; then %s, %s, %d columns bare, plants on them %d" % [m, there, wet.get("why"), r1.get("ok"), _tr().last, _tr().burnt.size(), _plants_at(_tr().burnt)])

	# many patches at once: what one step costs
	_tr().step_us = 0
	var many := {}
	for i in 23:
		var q := Vector3(m.x + float(i % 6) * 1.7, 0.0, m.y + 10.0 + float(i / 6) * 9.0)
		q.y = float(v.world.ground_y_at(q.x, q.z))
		many[_tr().burn(slot, "wave", q, Vector3.BACK)] = true
	await create_timer(3.0).timeout
	var t0 := Time.get_ticks_usec()
	var mm := SpellTraces.tiles(v.world, (_tr()._patch.values()[-1] as Dictionary)["black"], 0.0)
	var draw_us := Time.get_ticks_usec() - t0
	_gate("TC1b", _of_kind("scorch").size() == 24 and _tr()._patch.size() == 24 and mm.instance_count > 60 and _tr().step_us < 25000 and draw_us < 25000, "two dozen patches are worked out one a step",
		"%d rows %d patches, dearest step %d us, one drawn %d us (%d squares) on this machine" % [_of_kind("scorch").size(), _tr()._patch.size(), _tr().step_us, draw_us, mm.instance_count])
	_tr().rows().assign([row])
	await create_timer(1.0).timeout

	# the river
	var bank := _bank()
	var over := false
	var froze := {}
	var frost := ValleyMagicLife.spell_name({"substance": "cold", "form": "bolt"})
	if not bank.is_empty():
		there = await _set_down(bank[0])
		var mid: Vector2 = bank[1]
		froze = await _spell(Vector3(mid.x, v.world.water_level_at(mid.x, mid.y), mid.y), frost)
		var ice := SpellField.of(v).ice
		var on := Vector2.INF
		for cell: Vector2i in ice.cells():
			if _deep(RiverIce.mid(cell)) or on == Vector2.INF:
				on = RiverIce.mid(cell)
		if on != Vector2.INF:
			v.player_actor.global_position = Vector3(on.x, ice.top_at(on.x, on.y) + 0.1, on.y)
			await J.frames(self, 40)
			over = not v.player_actor.in_water and v.player_actor.global_position.y > ice.top_at(on.x, on.y) - 0.1 and _deep(on)
	for _i in 5:
		_tr().froze(slot, SpellField.of(v).ice.cells())        # a mantle's steps: still one ford, once
	_gate("TC2", over and _of_kind("ford").size() == 1 and int(_of_kind("ford")[0]["casts"]) == 1, "Frost on the country's river bears him over deep water", "bank %s there %s cast %s, ice %d, stands %s, fords %s" % [bank, there, froze.get("ok", froze), SpellField.of(v).ice.cells().size(), over, _of_kind("ford")])

	# the high place
	_dress()
	var kinds: Dictionary = SpellTraces.rules("beacon")["kinds"]
	var high: Array = _pl().plan_list.filter(func(r: Dictionary) -> bool: return kinds.has(String(r["poi"])) and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)))
	var id := ""
	var told := ""
	var dark := {}
	var no_light := -1
	var warm := false
	await _until(22.0)
	for hr: Dictionary in high:
		id = String(hr["id"])
		if not await _to(id, String(kinds[String(hr["poi"])])):
			continue
		_sky("clear", 0)
		for f: Dictionary in _pl()._place_spec(v, id, {})["facts"]:
			if String(f["k"]) == _tr()._word("fire"):
				told = String(f["v"])
		var spot := await _on_top(id)
		if spot == Vector3.INF:
			print("INFO %s: no level place on its top" % id)
			continue
		await _spell(spot, "Tide")
		no_light = _of_kind("beacon").size()
		dark = await _spell(spot, "Flame")
		await create_timer(1.5).timeout
		warm = _tr().warms(v.player_actor.global_position) and v._last_near_hearth
		break
	var lit := _of_kind("beacon")
	_gate("TC3", told != "" and no_light == 0 and lit.size() == 1 and SpellTraces.is_lit(lit[0], _tr().now()) and int(lit[0]["until"]) - _tr().now() > 400 and warm and SpellTraces.at(lit[0]).distance_to(Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)) < 4.4 and v.get_node_or_null("WatchFire") != null,
		"a watch-fire on a high place", "%d high places, %s; card '%s'; Tide lit %d; Flame %s; %s; warm %s; he %s" % [high.size(), id, told, no_light, dark.get("ok"), lit, warm, v.player_actor.global_position])

	# what people say
	var early := _tr().subjects().map(func(s: Dictionary) -> String: return String(s["topic"]))
	await _until(1.0)
	var names := _tr().subjects().map(func(s: Dictionary) -> String: return String(s["topic"]))
	var rum := ValleyLife.of(v).provider("rumours") as ValleyRumours
	var line := ""
	var about := ""
	for i in 60:
		var tr_s: Array = _tr().subjects()
		var t := rum.tell(v, {"kind": "innkeeper", "id": "sk_inn_%d" % i, "pos": tr_s[i % tr_s.size()]["pos"], "name": "an innkeeper"}) if not tr_s.is_empty() else {}
		if String(t.get("subject", "")).begins_with("trace:"):
			line = String(t["line"])
			about = String(t["subject"])
			break
	_gate("TC4", names.has("spell_scorch") and names.has("spell_ford") and names.has("spell_beacon") and not early.has("spell_beacon") and line != "" and not line.contains("{"),
		"people speak of what he left", "at first %s, then %s; '%s' (%s)" % [early, names, line, about])

	# the save
	var rows := _tr().rows().duplicate(true)
	var bare := _tr().burnt.keys()
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	_tr().rows().clear()                               # planted: what the load must bring back
	await create_timer(1.2).timeout
	var gone := _tr().burnt.is_empty()
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	var end := Time.get_ticks_msec() + 30000
	while _tr().burnt.is_empty() and Time.get_ticks_msec() < end:
		await process_frame
	var again := _tr().burnt.keys()
	bare.sort()
	again.sort()
	_gate("TC5", gone and _tr().rows() == rows and rows.size() >= 3 and again == bare and v.get_node_or_null("WatchFire") != null, "the save keeps them", "%d rows, %d and %d columns" % [rows.size(), bare.size(), again.size()])

	# days later
	var until_out := int(SpellTraces.num("scorch", "days", 6.0)) + 1
	for _i in until_out:
		ValleyOrientation.pass_minutes(v, 1440)
		await J.frames(self, 10)
	await create_timer(1.5).timeout
	_gate("TC6", _tr().rows().is_empty() and _tr().burnt.is_empty() and _tr().subjects().is_empty() and v.get_node_or_null("WatchFire") == null, "days later all of it is gone", "%s" % [_tr().rows()])
	_gate("TC7", int(trap.count) == 0, "no SCRIPT ERROR", str(trap.lines.slice(0, 4)))
	await _end(p.j)
