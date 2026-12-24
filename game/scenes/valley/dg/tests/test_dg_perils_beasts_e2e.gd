extends "res://scenes/valley/dg/tests/dg_perils_base.gd"
## Lane DG perils: beasts that raid the place, met (docs/cloud/dg/HAMLET.md "The raid seen"). From New Journey, with the
## world setup's own knob for beasts at its highest and robbers no commoner than the beasts need; when they come and what they eat the Chronicle decides.
##   COME    the pack of a raid the Chronicle told of comes out of the open country, and he is told; the settlers go in
##   APART   the wood's own pack neither wakes nor comes with it, and it does not break off with them
##   STORE   left alone it is at the store and gone again; the Chronicle's word stands
##   SAVE    a journey saved while they are there finds them still there
##   TURN    it turns on whoever stands before the store
##   COST    what it costs the main thread
##   DRIVEN  two of them hurt and the pack breaks: what it had is in the Chronicle's store again, once, and it is told
## Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_perils_beasts_e2e.gd

const DT := 0.05
const DAYS := 200
const SEED := 41               # beasts raid from a den on the home town's ground alone (seed 1 has none): this world's falls on a place there three times between day 210 and 310
const BEFORE := 140            # days let go by before the place is founded


func suite_name() -> String:
	return "DG_PERILS_BEASTS_E2E"


func set_up(menu: Node) -> void:
	menu.call(&"set_world_seed", SEED)
	var sc: Object = menu.get(&"schema_config")
	for kv: Array in [["economy.caravan_raid_rate", 2.0], ["monsters.pressure", "very_high"]]:
		print("  %s: %s" % [kv[0], str(sc.call(&"set_knob", kv[0], kv[1]))])


func undo_faults() -> void:
	ValleyHamletRaid.planted = &""


func play() -> void:
	for _i in BEFORE / 10:
		ValleyOrientation.pass_minutes(lv, 14400)
		await frames(2)
	if not await found():
		return
	var ev := await _wait(DAYS)
	if ev.is_empty():
		ok("COME", "beasts raid the place within %d days" % DAYS, false, false)
		return
	await _come(ev)
	await _saved()
	await _driven(ev)
	cost_row()


## Days pass until beasts have been there; whoever else comes is let go. The Chronicle's event.
func _wait(most: int) -> Dictionary:
	var ch: Object = lv.session.chronicle
	hm.raid.forget(slot)
	var from := int(ch.call(&"event_count"))
	at_home()
	for d in most:
		feed()
		await day()
		if d % 50 == 0:
			var p := hm.place(slot)
			print("  day %d: %d people, safety %.2f" % [d, int(p["population"]), float(p["safety"])])
		for ev: Dictionary in ch.call(&"events_since", from, 0.0, false):
			if int(ev["kind"]) == ValleyHamlet.EK_RAIDED and int(ev["place"]) == int(hm.place(slot)["id"]):
				print("  day %d: %s, took %d" % [d, ValleyHamlet.HAZARDS[int(ev["subkind"])], int(ev["payload0"])])
				if int(ev["subkind"]) == ValleyHamletRaid.BEASTS:
					return ev
				hm.raid.clear()
				hm.raid.forget(slot)
		from = int(ch.call(&"event_count"))
	return {}


func pack() -> Array:
	return hm.raid.live.get("men", [])


func beast(m: Dictionary) -> Dictionary:
	return lv.combat_encounters._targets_by_id.get(String(m["id"]), {})


func wood() -> Array[Dictionary]:
	return lv.combat_encounters._wolves.filter(func(w0: Dictionary) -> bool: return not w0.has("pack"))


func run(s: float, each := Callable()) -> void:
	var enc := lv.combat_encounters
	for k in int(s / DT):
		enc.set_player_targets([{"slot": slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
		raid_tick(DT)
		if each.is_valid():
			each.call()
		if hm.raid.live.is_empty() and k > 40:
			break


func _come(ev: Dictionary) -> void:
	hold_still(true)
	if lv.combat_encounters == null:
		lv.rebuild_combat_encounters(false)
	var said := hm.last_toast
	hm.raid.clear()
	ValleyHamletRaid.planted = &"nobody_comes"
	call_up()
	var none := not hm.raid.live.is_empty()
	ValleyHamletRaid.planted = &""
	call_up()
	var n := pack().size()
	var kinds := pack().filter(func(m: Dictionary) -> bool: return String(beast(m).get("kind", "")) == "wolf").size()
	ok("COME", "wolves come out of the open country, and he is told they are there", n >= 3 and kinds == n and hm.last_toast == ValleyHamlet.word("raid_there_beasts", {"place": NAME, "n": n})
		and said.contains(NAME), none, "%d; '%s' then '%s'" % [n, said, hm.last_toast])
	hm.people.refresh()
	ok("COME", "the settlers are indoors", hm.people.folk.size() > 0 and hm.people.folk.all(func(f: ValleyHamletPeople.Folk) -> bool: return f.phase == "in"), hm.people.folk.is_empty(), "%d" % hm.people.folk.size())
	# left alone
	far(60.0)
	var at0 := wood().map(func(w0: Dictionary) -> String: return "%s %s" % [w0["id"], w0["aggro"]])
	var near := {}
	var walls := {"n": 0}
	var rects := footprints()
	var store0 := float(hm.place(slot)["food"])
	run(150.0, func() -> void:
		for m: Dictionary in pack():
			var f := beast(m)
			if not f.is_empty():
				var p := Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)
				near[m["id"]] = minf(float(near.get(m["id"], INF)), p.distance_to(Vector2(fire.x, fire.z)))
				walls["n"] = int(walls["n"]) + (1 if inside_one(rects, p) else 0))
	var at_store := near.values().filter(func(d: float) -> bool: return d < 3.5).size()
	hm._places_tick = -1
	ok("STORE", "left alone they are at the store and gone again; the Chronicle's word stands", hm.raid.live.is_empty() and at_store == n and int(walls["n"]) == 0 and is_equal_approx(float(hm.place(slot)["food"]), store0)
		and hm.last_toast == ValleyHamlet.word("raid_lost_beasts", {"place": NAME}), at_store == 0, "%d of %d, %d times in a wall; '%s'" % [at_store, n, walls["n"], hm.last_toast])
	ok("APART", "the wood's own pack is where it was", wood().size() == 3 and wood().map(func(w0: Dictionary) -> String: return "%s %s" % [w0["id"], w0["aggro"]]) == at0
		and lv.combat_encounters._wolves.size() == 3, wood().is_empty())
	# the same raid once more, to be met: nothing was answered yet
	var rec: Dictionary = hm.state[slot]
	rec["raid_event"] = int(ev["id"]) & 0xFFFFFFFF
	rec["raid_tick"] = hm._now()
	rec["raid_who"] = int(ev["subkind"])


## Saved with the pack in the place, and read again: no body of theirs is in the save, only that they are there.
func _saved() -> void:
	at_home()
	call_up()
	var n := pack().size()
	hold_still(false)
	if not await round_trip():
		ok("SAVE", "save, title and Continue", false, false)
		return
	hm = ValleyHamlet.of(lv)
	hold_still(true)
	if lv.combat_encounters == null:
		lv.rebuild_combat_encounters(false)
	at_home()
	var rec: Dictionary = hm.state[slot]
	var kept := [rec["raid_event"], rec["raid_tick"], rec["raid_who"]]
	hm.raid.clear()
	hm.raid.forget(slot)                                   # the fault: a save that does not know of them
	call_up()
	var none := pack().is_empty()
	rec["raid_event"] = kept[0]
	rec["raid_tick"] = kept[1]
	rec["raid_who"] = kept[2]
	call_up()
	var kinds := pack().filter(func(m: Dictionary) -> bool: return String(beast(m).get("kind", "")) == "wolf").size()
	ok("SAVE", "after save, title and Continue the pack is still there, as many as before", n > 0 and pack().size() == n and kinds == n, not none, "%d, then %d" % [n, pack().size()])


func _driven(ev: Dictionary) -> void:
	at_home()
	if hm.raid.live.is_empty():
		call_up()
	var n := pack().size()
	lv.player_actor.global_position = fire + Vector3(3.0, 0.2, 3.0)
	var turned := {}
	run(14.0, func() -> void:
		for m: Dictionary in pack():
			if bool(beast(m).get("aggro", false)):
				turned[m["id"]] = true)
	ok("TURN", "they turn on whoever stands before the store", turned.size() == n and n > 0, n == 0, "%d of %d" % [turned.size(), n])
	ok("APART", "and the wood's pack does not wake with them", wood().all(func(w0: Dictionary) -> bool: return not bool(w0["aggro"])), wood().is_empty())
	# two are hurt, by the encounters' own rule for a player's blow; no more is needed
	hm._places_tick = -1
	var store0 := float(hm.place(slot)["food"])
	for m2: Dictionary in pack().slice(0, 2):
		for _k in 12:
			var f := beast(m2)
			if not bool(f["alive"]) or float(f["hp"]) < float(f["max_hp"]) * 0.4:
				break
			_strike(f)
	ValleyHamletRaid.planted = &"never_driven"
	lv.player_actor.global_position = fire + Vector3(3.0, 0.2, 3.0)
	run(2.0)
	var stays := int(hm.raid.live.get("kept", 0)) >= 1000
	ValleyHamletRaid.planted = &""
	var alive := pack().filter(func(m: Dictionary) -> bool: return bool(beast(m).get("alive", false))).size()
	run(40.0)
	hm.set_process(true)
	hm._dirty = true
	await told_all()
	hm._places_tick = -1
	var store1 := float(hm.place(slot)["food"])
	var took := int(ev["payload0"])
	ok("DRIVEN", "two hurt and the pack breaks: what it had is in the Chronicle's store again", hm.raid.live.is_empty() and alive > 0 and absf(store1 - store0 - took) <= 2.0, stays or took == 0,
		"%d of %d alive; %.0f, then %.0f; they had %d" % [alive, n, store0, store1, took])
	ok("DRIVEN", "it is told him, and only once taken", events(ValleyHamlet.EK_HELD).size() == 1 and hm.told.any(func(r: Dictionary) -> bool: return int(r["kind"]) == ValleyHamlet.EK_HELD and String(r["text"]).contains("wolves"))
		and not bool(hm.act(slot, ValleyHamlet.ACT_ANSWER, PackedInt64Array([int(ev["id"]), 1000]))["ok"]), events(ValleyHamlet.EK_HELD).is_empty(), String((hm.told[-1] as Dictionary)["text"]))
	hold_still(false)


func _strike(f: Dictionary) -> void:
	var from := (f["pos"] as Vector3) + Vector3(0.0, 0.0, 1.0)
	lv.player_actor.global_position = Vector3(from.x, lv.world.ground_y_at(from.x, from.z) + 0.05, from.z)
	lv.combat_encounters.apply_player_melee_hit(from + Vector3(0.0, 0.8, 0.0), Vector3(0.0, 0.0, -1.0),
		{"archetype": "arming_sword", "base_damage": 14.0, "guard_break": true, "target_id": String(f["id"])}, from, slot)
