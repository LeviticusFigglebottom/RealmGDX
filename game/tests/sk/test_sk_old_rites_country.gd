extends "res://tests/sk/test_sk_old_rites_live.gd"
## Cloud SK, an old rite in the open country (REALM_REGION=1), at places the country laid by itself: no place wears another's kind.
## Set, said here: the seed; a staff bought at the price of the wise-woman's table with coin given him; he is set down before the place
## and walks the last metres; the clock is let run to the rite's hour; the school it asks for, where the staff does not have it.
##   OC1  the country has laid places with an old rite: told, which
##   OC2  the first two of them, each of another kind: its rite is done by his keys, and its body shows it
##   OC3  he goes six hundred metres off and the body is let go; he comes back, and it stands as he left it
##   OC4  quick save, quick load: the same; and it cannot be done again
##   OC5  no SCRIPT ERROR
## Env: Y_COUNTRY_SEED (5). Run: godot --headless --path game --script res://tests/sk/test_sk_old_rites_country.gd   (some minutes, 4 GB)


func _dress() -> void:
	_pl().ensure_plan(v)


func _far(id: String) -> bool:
	var at: Vector3 = _pl().plan_row(id)["pos"]
	for a in 8:
		var q := Vector2(at.x, at.z) + Vector2.from_angle(TAU * float(a) / 8.0) * 600.0
		if v.world.region.design.playable().has_point(q):
			v.world.teleport_player(v.player_actor, Vector3(q.x, float(v.world.ground_y_at(q.x, q.y)) + 0.1, q.y))
			await create_timer(4.0).timeout
			return not _pl().bodies.is_up(id)
	return false


func _ground_in(at: Vector3) -> bool:
	var end := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end:
		if v.world.ground_live_at(at.x, at.z) and not v.world.is_held(v.player_actor):
			return true
		await J.frames(self, 10)
	return false


## Set down before it, the ground let come in, the rest on foot.
func _to(id: String, hook: String) -> bool:
	var pl := _pl()
	var lie: Dictionary = pl.bodies.rows[id]["lie"]
	var yaw := float(lie["yaw"])
	var from := (lie["mid"] as Vector2) + Vector2(sin(yaw), cos(yaw)) * (PoiBody.half_of(String(pl.plan_row(id)["poi"])).y + 5.0)
	LJ.stand(v, Vector3(from.x, 0.0, from.y))
	if not await _ground_in(Vector3(from.x, 0.0, from.y)):
		return false
	LJ.stand(v, Vector3(from.x, 0.0, from.y))
	if not await _up(id):
		return false
	var hs := pl.bodies.hooks_of(id, hook)
	if hs.is_empty():
		return false
	await LJ.walk_to(self, v, hs[0]["pos"], 0.0)
	await J.frames(self, 6)
	return true


func _digest(id: String) -> String:
	return String(_pl().bodies.made_of(id).get("vdigest", "-"))


func _run() -> void:
	least = 5
	OS.set_environment("REALM_REGION", "1")
	var p := QP.new(self, "sk_rites_country")
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5)
	v = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("OC1", false, "New Journey boots with the country on")
		await _end(p.j)
		return
	trap = p.trap
	v.enable_autosave = false
	slot = v.local_slot
	_dress()
	var c := ValleyMagicLife.craft(v)
	v.session.surfaces.credit_coin(slot, 100)
	v.session.purse.reconcile(slot)
	c.buy_staff(slot, v.valley_gear.gear)
	await J.frames(self, 20)
	var here: Array = _pl().country_list.filter(func(r: Dictionary) -> bool: return not OldRites.kind(String(r["poi"])).is_empty())
	_gate("OC1", not here.is_empty(), "the country has laid places with an old rite", str(here.map(func(r: Dictionary) -> String: return "%s (%d, %d)" % [r["poi"], (r["pos"] as Vector3).x, (r["pos"] as Vector3).z])))
	var done := {}
	var seen := {}
	for row: Dictionary in here:
		var poi := String(row["poi"])
		if done.size() >= 2 or seen.has(poi):
			continue
		seen[poi] = true
		var id := String(row["id"])
		var r: Dictionary = OldRites.kind(poi)["rites"][0]
		if r.has("sky"):
			continue                                     # it waits for a storm: test_sk_old_rites_all makes one
		await _until({"night": 22.5, "dusk": 18.2, "dawn": 6.2}.get(String(r.get("hours", "")), 6.3 if r.has("band") else 11.0))
		var there := await _to(id, String(r.get("at", "act")))
		var before := _digest(id)
		var how := ""
		if r.has("cast"):
			var school := String(r["cast"][0])
			if not c.knows(slot, "schools", school):
				J.grant(v, 12, 200, [school], [])
				await J.write(self, v, [[school, "bolt"]])
				await _to(id, String(r["at"]))
			var sp := v._valley_spells().spells_of(slot).filter(func(x: Dictionary) -> bool: return String(x["school"]) == school)
			how = String(sp[0]["name"]) if not sp.is_empty() else ""
			await _cast_at(id, r, how)
		else:
			await _open_card(id)
			LJ.press_card(v, OldRites.PRE + String(r["id"]))
			await J.frames(self, 10)
		await _shut_card()
		var ok := OldRites.is_done(_pl().store(v).place(id), String(r["id"]))
		await _up(id)
		_gate("OC2", there and ok and _digest(id) != before, "%s.%s in the country" % [poi, r["id"]], "there %s done %s by %s, body changed %s, last %s, thing %s, he %s" % [there, ok, how, _digest(id) != before, OldRites.last, OldRites.thing_of(_pl(), id, r) if r.has("cast") else "", v.player_actor.global_position])
		if ok:
			done[id] = [r, _digest(id)]
	for id: String in done:
		var gone := await _far(id)
		var back := await _to(id, String((done[id][0] as Dictionary).get("at", "act")))
		_gate("OC3", gone and back and _digest(id) == String(done[id][1]), "he goes far off and comes back: it stands as he left it", "let go %s back %s same %s" % [gone, back, _digest(id) == String(done[id][1])])
	await J.press(self, &"quick_save")
	await J.frames(self, 10)
	await J.press(self, &"quick_load")
	await J.frames(self, 30)
	_dress()
	for id: String in done:
		var r: Dictionary = done[id][0]
		var back := await _to(id, String(r.get("at", "act")))
		var pst := _pl().store(v).place(id)
		_gate("OC4", back and OldRites.is_done(pst, String(r["id"])) and _digest(id) == String(done[id][1]) and not OldRites.open(String(_pl().plan_row(id)["poi"]), pst).any(func(o: Dictionary) -> bool: return o["id"] == r["id"]),
			"kept by a save, and over", "back %s same %s" % [back, _digest(id) == String(done[id][1])])
	_gate("OC5", int(trap.count) == 0 and not done.is_empty(), "no SCRIPT ERROR", str(trap.lines.slice(0, 4)))
	await _end(p.j)
