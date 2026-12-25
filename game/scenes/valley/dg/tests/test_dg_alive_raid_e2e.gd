extends "res://scenes/valley/dg/tests/dg_alive_base.gd"
## Lane DG alive: the raid seen (docs/cloud/dg/HAMLET.md). From New Journey, with the world setup's own
## `economy.caravan_raid_rate` at its highest, so that the Chronicle robs the place within the season; when, by whom and
## of how much it alone decides.
##   PLACE    three houses and a hearth raised by the works' own rules, named, fed and settled by the Chronicle
##   RAID     the Chronicle's raid is met: men with arms come in from the road and go to the store; he is told they are there
##   INDOORS  the settlers are inside while they are about
##   SAVE     a journey saved in the middle finds them still there
##   LOST     nobody hinders them: they take it and go, and the Chronicle's store stays as it told
##   WON      a second raid is beaten off: the food goes back into the Chronicle's store, once, and it is told
##   TORCH    the one with the torch lights a house that is not the player's own
##   LATE     a raid of long ago is not met
## Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_alive_raid_e2e.gd

const DT := 0.05

var hm: ValleyHamlet = null
var fire := Vector3.ZERO
var torched: Array[int] = []


func suite_name() -> String:
	return "DG_ALIVE_RAID_E2E"


func set_up(menu: Node) -> void:
	var sc: Object = menu.get(&"schema_config")
	print("  raid rate: %s" % str(sc.call(&"set_knob", "economy.caravan_raid_rate", 10.0)))


func undo_faults() -> void:
	ValleyHamletRaid.planted = &""


func play() -> void:
	hm = ValleyHamlet.of(lv)
	if not await _found():
		return
	var first := await _wait_for_raid(200)
	if first.is_empty():
		ok("RAID", "the Chronicle raids the place within 200 days", false, false)
		return
	await _seen(first)
	var second := await _wait_for_raid(200)
	if second.is_empty():
		ok("WON", "the Chronicle raids the place again", false, false)
		return
	await _won(second)
	_late()


## The house of 4 x 4 m again and again on one spot of ground: three round a hearth in the open.
func _found() -> bool:
	var o := await clear_ground(20.0, 16.0, 0.5, 66, 70.0)
	if not o.is_finite():
		ok("PLACE", "there is ground for a place", false, false)
		return false
	await stand(o + Vector3(10.0, 0.0, 14.0))
	stock(900)
	var all := raise(o, 2) and raise(o + Vector3(8.0, 0.0, 0.0), 2) and raise(o + Vector3(16.0, 0.0, 0.0), 2)
	for k in 3:
		all = put("bed", o + Vector3(8.0 * k + 3.0, 0.0, 1.0), 0) != 0 and all
	all = put("hearth", o + Vector3(11.0, 0.0, 11.0), 0) != 0 and all
	hm._kept_slot = -1
	var sv := hm.survey(slot)
	fire = sv.get("hearth", Vector3.ZERO)
	var f := hm.found(slot, "Thornwick")
	lv.session.surfaces.credit_goods(slot, &"grain", 60)
	for _i in 4:
		hm.give_food(slot, "grain", 5)
	var p := hm.place(slot)
	ok("PLACE", "three houses and a hearth are a place with a name", all and bool(f["ok"]) and String(p.get("name", "")) == "Thornwick", p.is_empty(), "%s; %s" % [str(f), str(sv.get("houses", []).size())])
	return bool(f["ok"])


## A day goes by, until six in the morning: as for one who sleeps the night.
func _day() -> void:
	var m := posmod(6 * 60 - posmod(ValleyOrientation.visible_minute(lv), 1440), 1440)
	ValleyOrientation.pass_minutes(lv, m if m > 0 else 1440)
	await frames(2)
	for _i in 600:
		if not hm._dirty:
			break
		await process_frame


## Days pass until the Chronicle has robbed the place anew. Its event, {} when it did not.
func _wait_for_raid(most: int) -> Dictionary:
	var ch: Object = lv.session.chronicle
	hm.raid.forget(slot)
	var from := int(ch.call(&"event_count"))
	lv.player_actor.global_position = fire + Vector3(6.0, 0.2, 4.0)
	for d in most:
		if float(hm.place(slot)["food_days"]) < 30.0 or float(hm.place(slot)["food"]) < 400.0:
			hm.act(slot, ValleyHamlet.ACT_GIVE, PackedInt64Array([0, 600]))
		await _day()
		if d % 25 == 0:
			var p := hm.place(slot)
			print("  day %d (tick %d): %d people in %d households, needs %s, food %.0f, safety %.2f" % [d, hm._now(), int(p["population"]), int(p["households"]), str(p["needs"]), float(p["food"]), float(p["safety"])])
		for ev_v: Variant in ch.call(&"events_since", from, 0.0, false):
			var ev: Dictionary = ev_v
			if int(ev["kind"]) == ValleyHamlet.EK_RAIDED and int(ev["place"]) == int(hm.place(slot)["id"]):
				print("  day %d: raid %d, %s, took %d; the store %.0f; '%s'" % [d, int(ev["id"]) & 0xFFFFFFFF, ValleyHamlet.HAZARDS[int(ev["subkind"])], int(ev["payload0"]), float(hm.place(slot)["food"]), hm.last_toast])
				return ev
		from = int(ch.call(&"event_count"))
	return {}


func _men() -> Array:
	return hm.raid.live.get("men", [])


## Plays `s` seconds of the raid: the encounters, the raid and the works, as the frames do. `each` once a step.
func _run(s: float, each := Callable()) -> void:
	var enc := lv.combat_encounters
	for k in int(s / DT):
		enc.set_player_targets([{"slot": slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
		hm.raid.tick(DT)
		w._doors()
		if each.is_valid():
			each.call()
		if hm.raid.live.is_empty() and k > 40:
			break


func _far_from_all() -> void:
	# over the hill, but near enough to know: outside every man's notice (22 m), inside the raid's own reach
	for a in 16:
		var q := Vector2(fire.x, fire.z) + Vector2.from_angle(TAU * a / 16.0) * 62.0
		var y := lv.world.ground_y_at(q.x, q.y)
		var clear := lv.world.is_walkable(Vector3(q.x, y, q.y))
		for m: Dictionary in _men():
			clear = clear and (m["out"] as Vector2).distance_to(q) > 40.0
		if clear:
			lv.player_actor.global_position = Vector3(q.x, y + 0.1, q.y)
			return


func _seen(ev: Dictionary) -> void:
	lv.set_process(false)
	lv.set_physics_process(false)
	hm.set_process(false)
	if lv.combat_encounters == null:
		lv.rebuild_combat_encounters(false)
	var said := hm.last_toast
	ValleyHamletRaid.planted = &"nobody_comes"
	hm.raid.tick(2.0)
	var none := not hm.raid.live.is_empty()
	ValleyHamletRaid.planted = &""
	hm.raid.tick(2.0)
	var men := _men().size()
	var far := INF
	for m: Dictionary in _men():
		far = minf(far, (m["out"] as Vector2).distance_to(Vector2(fire.x, fire.z)))
	ok("RAID", "the raid the Chronicle told of is there: armed men off the road, and he is told they are there now", men >= 2 and far > 20.0 and said.contains("Thornwick") and said.contains("not gone yet"), none,
		"%d men from %.0f m; '%s' then '%s'" % [men, far, said, hm.last_toast])
	var open := hm.raid.open_for(slot)
	if open.is_empty():
		return
	ok("RAID", "it is that raid and no other", int(open["event"]) == (int(ev["id"]) & 0xFFFFFFFF), int(open["event"]) == 0)
	hm.people.refresh()
	var inside := hm.people.folk.filter(func(f: ValleyHamletPeople.Folk) -> bool: return f.phase == "in").size()
	ok("INDOORS", "every settler has gone in", inside == hm.people.folk.size() and inside > 0, hm.people.folk.is_empty(), "%d of %d" % [inside, hm.people.folk.size()])
	# saved in the middle of it
	hm.set_process(true)
	lv.set_process(true)
	lv.set_physics_process(true)
	if not await round_trip():
		ok("SAVE", "save, title and Continue", false, false)
		return
	hm = ValleyHamlet.of(lv)
	lv.set_process(false)
	lv.set_physics_process(false)
	hm.set_process(false)
	if lv.combat_encounters == null:
		lv.rebuild_combat_encounters(false)
	lv.player_actor.global_position = fire + Vector3(6.0, 0.2, 4.0)
	var kept_open := hm.raid.open_for(slot)
	if hm.raid.live.is_empty():
		hm.raid.tick(2.0)
	ok("SAVE", "after save, title and Continue they are still there, of the same raid", _men().size() == men and int(kept_open.get("event", 0)) == int(open["event"]), int(kept_open.get("event", 0)) == 0, "%d men" % _men().size())
	# LOST: he keeps away
	var fires: ValleyWorksFire = w.fire
	_far_from_all()
	var store0 := float(hm.place(slot)["food"])
	var near := {}
	var rects := footprints()
	var walls := {"n": 0}
	var watch := func() -> void:
		for m: Dictionary in _men():
			var f: Dictionary = lv.combat_encounters._targets_by_id.get(String(m["id"]), {})
			if not f.is_empty():
				var p := Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)
				near[m["id"]] = minf(float(near.get(m["id"], INF)), p.distance_to(Vector2(fire.x, fire.z)))
				walls["n"] = int(walls["n"]) + (1 if inside_one(rects, p) else 0)
	var wall_id := 0
	for m2: Dictionary in _men():
		wall_id = maxi(wall_id, int(m2["wall"]))
	_run(150.0, watch)
	var at_store := near.values().filter(func(d: float) -> bool: return d < 3.5).size()
	ok("LOST", "left alone they come to the store and are gone with it; the Chronicle's word stands", hm.raid.live.is_empty() and at_store >= men - 1 and is_equal_approx(float(hm.place(slot)["food"]), store0)
		and hm.last_toast == ValleyHamlet.word("raid_lost", {"place": "Thornwick"}) and hm.raid.open_for(slot).is_empty(), at_store == 0, "%d of %d at the store, %d times in a wall; '%s'" % [at_store, men, walls["n"], hm.last_toast])
	ok("LOST", "and none of them went through a wall", int(walls["n"]) == 0, rects.is_empty())
	if wall_id != 0:
		var own := String(hm.survey(slot)["own"])
		var his := false
		for b: Dictionary in w.buildings(slot):
			if "w:" + str(b["id"]) == own:
				his = (b["pieces"] as Array).has(wall_id)
		ok("TORCH", "one of them held a torch to a house that is not his own", fires._torches.size() == 1 and int(fires._torches[0]["id"]) == wall_id and not his, his, "piece %d" % wall_id)
		fires._torches.clear()
	else:
		print("  (info) %d men: none carried a torch" % men)
	lv.set_process(true)
	lv.set_physics_process(true)
	hm.set_process(true)


func _won(ev: Dictionary) -> void:
	lv.set_process(false)
	lv.set_physics_process(false)
	hm.set_process(false)
	hm.raid.tick(2.0)
	if hm.raid.live.is_empty():
		hm.raid.tick(2.0)
	var men := _men().size()
	var store0 := float(hm.place(slot)["food"])
	var ch: Object = lv.session.chronicle
	# he meets them: they turn on him by themselves once he is near
	lv.player_actor.global_position = fire + Vector3(3.0, 0.2, 3.0)
	var turned := {}
	var watch := func() -> void:
		for m: Dictionary in _men():
			var f: Dictionary = lv.combat_encounters._targets_by_id.get(String(m["id"]), {})
			if not f.is_empty() and bool(f["aggro"]):
				turned[m["id"]] = true
	_run(14.0, watch)
	ok("WON", "they turn on whoever stands before the store", turned.size() > 0, men == 0, "%d of %d" % [turned.size(), men])
	# and he beats them: each struck down by the encounters' own blow
	for m2: Dictionary in _men():
		for _k in 30:
			var f2: Dictionary = lv.combat_encounters._targets_by_id.get(String(m2["id"]), {})
			if f2.is_empty() or not bool(f2["alive"]):
				break
			_strike(f2)
	_run(6.0)
	hm.set_process(true)
	hm._dirty = true
	await frames(80)
	hm._places_tick = -1
	var store1 := float(hm.place(slot)["food"])
	var took := int(ev["payload0"])
	var held: Array = (ch.call(&"events_since", int(ch.call(&"event_count")) - 60, 0.0, false) as Array).filter(func(e: Dictionary) -> bool: return int(e["kind"]) == ValleyHamlet.EK_HELD)
	ok("WON", "beaten off, what they had taken is in the Chronicle's store again", hm.raid.live.is_empty() and absf(store1 - store0 - took) <= 2.0, absf(store1 - store0) < 1.0, "%.0f, then %.0f; they had taken %d" % [store0, store1, took])
	ok("WON", "it is written there and told him in words", held.size() == 1 and hm.told.any(func(r: Dictionary) -> bool: return int(r["kind"]) == ValleyHamlet.EK_HELD), held.is_empty(), String((hm.told.back() as Dictionary)["text"]))
	var again := hm.act(slot, ValleyHamlet.ACT_ANSWER, PackedInt64Array([int(ev["id"]), 1000]))
	ok("WON", "and only once", not bool(again["ok"]) and String(again["reason"]) == "no_raid", bool(again["ok"]))
	lv.set_process(true)
	lv.set_physics_process(true)


## One of his own cuts, by the encounters' rule for a player's blow (reach, guard, armour, poise).
func _strike(f: Dictionary) -> void:
	var at: Vector3 = f["pos"]
	var from := at + Vector3(0.0, 0.0, 1.1)
	lv.player_actor.global_position = Vector3(from.x, lv.world.ground_y_at(from.x, from.z) + 0.05, from.z)
	lv.combat_encounters.apply_player_melee_hit(from + Vector3(0.0, 1.2, 0.0), Vector3(0.0, 0.0, -1.0),
		{"archetype": "arming_sword", "base_damage": 40.0, "guard_break": true, "target_id": String(f["id"])}, from, slot)


func _late() -> void:
	var rec: Dictionary = hm.state[slot]
	rec["raid_event"] = 5
	rec["raid_who"] = 3
	rec["raid_tick"] = hm._now() - 10
	var fresh := not hm.raid.open_for(slot).is_empty()
	rec["raid_tick"] = hm._now() - int(ValleyHamletRaid.num("lasts_min")) - 1
	ok("LATE", "a raid of long ago is met by nobody", fresh and hm.raid.open_for(slot).is_empty(), not fresh)
