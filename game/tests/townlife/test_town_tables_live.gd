extends SceneTree
## Cloud CT: an inn's tables in the running game (TownTables, TableSets). New Journey, seed 1, the near country: at half past seven in the evening
## he stands in the inn of each place, and at the Flagon in Belorgard.
##   TL1  who sits there is found, and at least half of the benches that have a table before them have a mug on it
##   TL2  every thing stands on a board: 0.4 to 1.1 m over the floor, inside the house, in no other thing
##   TL3  the places eat as their people do, and with nobody there nothing is laid (planted: at four in the morning)
##   TL4  in a country inn he sits down on the place left for him: he is among those who sit, a mug stands before him, and he gets up and is
##        half a metre off again (the small table before him is no wall)
##   godot --headless --path game --script res://tests/townlife/test_town_tables_live.gd [-- seed=1]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


## He sits down where a place is left and gets up again: "" when all went well, else what did not.
func _sits(ev: TownEvening, name: String) -> String:
	var pc: Node3D = c.v.player_actor
	var s: Dictionary = (ev.room["seats"] as Array).back()
	var fl := float(ev.room["floor"])
	var had := pc.global_position
	pc.global_position = Vector3((s["at"] as Vector3).x, fl + 0.05, (s["at"] as Vector3).z) + Vector3(sin(float(s["yaw"])), 0.0, cos(float(s["yaw"]))) * 0.9
	await c.seconds(0.4)
	if not bool(pc.call(&"take_seat", Vector3((s["at"] as Vector3).x, fl, (s["at"] as Vector3).z), float(s["yaw"]))):
		pc.global_position = had
		return name + ": he cannot sit"
	for k in 12:
		await c.seconds(0.25)
		if (TownTables.who_sits(c.tl(), c.v)["sitters"] as Array).any(func(x: Dictionary) -> bool: return x["key"] == "me"):
			break
	var who := TownTables.who_sits(c.tl(), c.v)
	var things := TableSets.plan(who["sitters"], TownTables.top_of(c.v, fl), who["hour"], who["people"], who["wealth"], int(who["seed"]), int(who["day"]), who["tables"])
	var out := ""
	if not (who["sitters"] as Array).any(func(x: Dictionary) -> bool: return x["key"] == "me"):
		out = name + ": he is not among them"
	elif not things.any(func(x: Dictionary) -> bool: return x["key"] == "me" and String(x["model"]).begins_with("mug_")):
		out = name + ": no mug before him"
	print("  %s: he sits, %s" % [name, str(things.filter(func(x: Dictionary) -> bool: return x["key"] == "me").map(func(x: Dictionary) -> String: return x["model"]))])
	var sat_at := pc.global_position
	pc.call(&"leave_seat")
	await c.seconds(1.5)
	if bool(pc.call(&"on_seat")) or (Vector2(pc.global_position.x, pc.global_position.z).distance_to(Vector2(sat_at.x, sat_at.z)) < 0.2 and out == ""):
		out = name + ": he does not get up"
	pc.global_position = had
	return out


func _run() -> void:
	var sv := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sv = int(a.get_slice("=", 1))
	c = LC.new()
	if not c.gate("TL0", await c.boot_seed(self, "town_tables", sv, {}), "New Journey with the near country"):
		quit(await c.end("TOWN TABLES"))
		return
	var ev: TownEvening = c.tl().handlers["evening"]
	var bare: Array = []
	var bad: Array = []
	var laid := 0
	var met := 0
	var sat: Array = []
	var boards := 0                       # country rooms where somebody has a mug before him
	var inns: Array = SettlementServices.design_of(c.v).settlement_recs.map(func(rec: Dictionary) -> Array:
		for b: Dictionary in rec["buildings"]:
			if String(b["role"]) == "inn":
				return [rec["name"], Vector2(b["pos"]), rec]
		return [rec["name"], Vector2.INF, rec])
	inns.append(["the Flagon", Vector2(-23.0, -22.0), {}])
	for inn: Array in inns:
		if inn[1] == Vector2.INF:
			continue
		await c.pass_to_hour(19.5)
		if not (inn[2] as Dictionary).is_empty():
			await c.into(inn[2])
		await c.go(inn[1])
		var who := {}
		for k in 40:
			await c.seconds(0.5)
			who = TownTables.who_sits(c.tl(), c.v)
			if (who["sitters"] as Array).size() >= 2:
				break
		var sit: Array = who["sitters"]
		if sit.is_empty():
			print("  %s: nobody on a bench (people %s, evening house %s, seated %d)" % [inn[0], who["people"], ev._room_of, ev.seated.size()])
			continue
		met += 1
		var fl: float = sit[0]["pos"].y
		for a: Dictionary in ev.seated.values():
			for t: Dictionary in ev.room.get("tables", []):
				if not bool(a["sit"]) and Vector2(a["pos"].x, a["pos"].z).distance_to(Vector2(t["pos"].x, t["pos"].z)) < 0.5:
					bad.append("%s: %s stands in a table" % [inn[0], a["name"]])
		var feel := TownTables.top_of(c.v, fl)
		var t0 := Time.get_ticks_usec()
		var things := TableSets.plan(sit, feel, who["hour"], who["people"], who["wealth"], int(who["seed"]), int(who["day"]), who["tables"])
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var at_table := sit.filter(func(s: Dictionary) -> bool:
			var y := float(feel.call(Vector2(s["pos"].x, s["pos"].z) + Vector2(sin(float(s["yaw"])), cos(float(s["yaw"]))) * TableSets.rule("reach_m")))
			return not is_nan(y) and y - fl >= TableSets.rule("low_m") and y - fl <= TableSets.rule("high_m"))
		var mugs := things.filter(func(x: Dictionary) -> bool: return String(x["model"]).begins_with("mug_"))
		laid += things.size()
		boards += int(not mugs.is_empty() and not (inn[2] as Dictionary).is_empty())
		print("  %s, %s, %.1f h: %d on benches, %d at a table, %d mugs, %.1f ms: %s" % [inn[0], who["people"], who["hour"], sit.size(), at_table.size(), mugs.size(), ms, ", ".join(PackedStringArray(things.map(func(x: Dictionary) -> String: return x["model"])))])
		if mugs.size() * 2 < at_table.size():
			bare.append(inn[0])
		if not (inn[2] as Dictionary).is_empty() and not ev.room.get("seats", []).is_empty() and not mugs.is_empty():
			sat.append(await _sits(ev, inn[0]))
		for i in things.size():
			var p: Vector3 = things[i]["pos"]
			if String(things[i]["model"]).begins_with("stand_"):
				continue
			if p.y - fl < 0.4 or p.y - fl > 1.1 or Vector2(p.x, p.z).distance_to(inn[1]) > 9.0:
				bad.append("%s: %s at %s" % [inn[0], things[i]["model"], p])
			for k2 in i:
				if not String(things[k2]["model"]).begins_with("stand_") and p.distance_to(things[k2]["pos"]) < TableSets.half_of(things[i]["model"]) + TableSets.half_of(things[k2]["model"]) - 0.001:
					bad.append("%s: %s in %s" % [inn[0], things[i]["model"], things[k2]["model"]])
	c.gate("TL1", met >= 3 and laid > 20 and boards >= 2 and bare.is_empty(), "%d rooms with people on benches, %d of the country with a board to eat at, %d things laid" % [met, boards, laid], str(bare))
	c.gate("TL2", bad.is_empty(), "each on a board and in no other thing", str(bad.slice(0, 6)))
	c.gate("TL4", not sat.is_empty() and sat.has("") and sat.count("") * 2 >= sat.size(), "he sits at a table with a mug before him, and gets up again", str(sat))
	await c.pass_to_hour(4.0)
	await c.seconds(3.0)
	var night := TownTables.who_sits(c.tl(), c.v)
	c.gate("TL3", (night["sitters"] as Array).is_empty(), "at four in the morning nobody sits there and nothing is laid", str(night["sitters"]))
	quit(await c.end("TOWN TABLES"))
