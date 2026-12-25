extends "res://scenes/valley/dg/tests/dg_perils_base.gd"
## Lane DG perils: the dead of a raid, and the settlers who stand (docs/cloud/dg/HAMLET.md "The raid seen", "The dead of
## a raid"). From New Journey, the world setup's raid rate at its highest; the raids, and who dies in one, are the Chronicle's.
##   WHO     the one who lies there is the one missing in the Chronicle's household; everybody else keeps his name
##   WHERE   where he fell while the raiders are there; afterwards on open ground behind the houses
##   STAND   he stands by the hearth: the fit come out to him, and strike the raiders; without him nobody does
##   LIVE    whoever of them has had enough goes in; nobody dies of it, and afterwards all are themselves again
##   SAVED   a journey saved with the raiders at the door, a dead one there and settlers out finds all of it again
##   BURY    a spade, two spells and the ways' own grave: he is laid in it and it closes; no stray stroke opens it
##   SAVE    after save, title and Continue the grave and the names are as they were
##   OTHERS  whom he did not bury the others bury on the next day
## Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_perils_dead_e2e.gd

const DT := 0.05
const DAYS := 500

var names := {}                    # who lived there, the evening before
var was_rows: Array = []           # and the Chronicle's households then


func suite_name() -> String:
	return "DG_PERILS_DEAD_E2E"


func set_up(menu: Node) -> void:
	print("  raid rate: %s" % str((menu.get(&"schema_config") as Object).call(&"set_knob", "economy.caravan_raid_rate", 10.0)))


func undo_faults() -> void:
	ValleyHamletFallen.planted = &""
	ValleyHamletStand.planted = &""


func play() -> void:
	if not await found():
		return
	var ev := await _wait(DAYS)
	if ev.is_empty():
		ok("WHO", "somebody dies in a raid within %d days" % DAYS, false, false)
		return
	hold_still(true)
	_who(ev)
	_where(true)
	_stand()
	await _saved()
	_where(false)
	cost_row()
	await _bury()
	await _others()


func folk_names() -> Dictionary:
	hm.people.refresh()
	var out := {}
	for f: ValleyHamletPeople.Folk in hm.people.folk:
		out[f.full_name] = f.age
	return out


## Days pass until a raid of people has its dead. The Chronicle's event.
func _wait(most: int) -> Dictionary:
	var ch: Object = lv.session.chronicle
	hm.raid.forget(slot)
	var from := int(ch.call(&"event_count"))
	at_home()
	for d in most:
		feed()
		names = folk_names()
		was_rows = (hm.place(slot).get("people", []) as Array).duplicate(true)
		await day()
		for ev: Dictionary in ch.call(&"events_since", from, 0.0, false):
			if int(ev["kind"]) == ValleyHamlet.EK_RAIDED and int(ev["place"]) == int(hm.place(slot)["id"]):
				print("  day %d: %s, dead %d, of %d people" % [d, ValleyHamlet.HAZARDS[int(ev["subkind"])], int(ev["payload1"]), names.size()])
				if int(ev["payload1"]) > 0 and int(ev["subkind"]) in ValleyHamletRaid.MET:
					return ev
				hm.raid.clear()
				hm.raid.forget(slot)
		from = int(ch.call(&"event_count"))
	return {}


func _dead() -> Dictionary:
	var rows := hm.fallen.of_slot(slot)
	return rows[0] if not rows.is_empty() else {}


static func _folk_of(line: String) -> Array:
	return Array(line.split(" ")).map(func(t: String) -> Dictionary: return {"sex": 1 if t[0] == "f" else 0, "age": int(t.substr(1))})


func _who(ev: Dictionary) -> void:
	var now := folk_names()
	var r := _dead()
	var gone: Array = names.keys().filter(func(n: String) -> bool: return not now.has(n))
	var who := hm.fallen.name_of(r) if not r.is_empty() else ""
	if gone != [who]:
		var brief := func(rows: Array) -> String: return str(rows.map(func(h: Dictionary) -> String: return "%d:%s" % [int(h["id"]) & 0xFFFF, str((h["members"] as Array).map(func(m: Dictionary) -> String: return "%s%d" % ["f" if int(m["sex"]) == 1 else "m", int(m["age"])]))]))
		print("  (info) %s\n    before %s\n    kept   %s\n    now    %s\n    names %s, then %s" % [str(r), brief.call(was_rows), brief.call(hm.fallen._rows.get(slot, [])), brief.call(hm.place(slot).get("people", [])), str(names), str(now)])
	# the fault: take the first grown one of any household that is smaller, whoever is missing
	ValleyHamletFallen.planted = &"any_of_them"
	var was := [{"id": 1, "members": [{"sex": 0, "age": 40}, {"sex": 1, "age": 38}, {"sex": 1, "age": 20}]}]
	var after := [{"id": 1, "members": [{"sex": 0, "age": 40}, {"sex": 1, "age": 20}]}]
	var wrong := int(ValleyHamletFallen.missing(was, after)["mi"]) == 1
	ValleyHamletFallen.planted = &""
	var right := int(ValleyHamletFallen.missing(was, after)["mi"]) == 1
	# [before, after, who]: "sex age" of each. Come of age that night; a child born that day; two of one age, the first falls;
	# a grown one before a child a year younger
	for t: Array in [["f15 m9 m40", "m9 m40", 0], ["m40 f38 f20", "f38 f20 f0", 0], ["f20 f20 m17", "f20 m17", 0], ["f16 f15 m30", "f15 m30", 0], ["m12 f38 m5", "m13 m5", 1]]:
		var got := ValleyHamletFallen.missing([{"id": 1, "members": _folk_of(t[0])}], [{"id": 1, "members": _folk_of(t[1])}])
		if int(got.get("mi", -1)) != int(t[2]):
			right = false
			print("  (info) %s, then %s: %s fell, not %d" % [t[0], t[1], str(got.get("mi", "nobody")), t[2]])
	ok("WHO", "the one who lies there is the one missing, and the others have the names they had", right and int(r.get("event", 0)) == int(ev["id"]) & 0xFFFFFFFF and gone == [who] and now.keys().all(func(n: String) -> bool: return names.has(n)),
		wrong, "'%s'; missing %s; %d lived there, %d do" % [who, str(gone), names.size(), now.size()])


func _where(on: bool) -> void:
	var r := _dead()
	var p := hm.fallen.at(slot, r)
	var flat := Vector2(p.x, p.z)
	var d := flat.distance_to(Vector2(fire.x, fire.z))
	hm._kept_slot = -1
	var door := INF
	for b: Dictionary in hm.survey(slot)["houses"]:
		door = minf(door, flat.distance_to(b.get("door_out", Vector2.INF)))
	var free := not inside_one(footprints(), flat)
	if on:
		ok("WHERE", "while the raiders are there he lies where he fell, at a door", free and door < 2.5, d > 17.0, "%.1f m from a door" % door)
		return
	hm.fallen.tick(2.0)
	var t := Clock.usec()
	hm.fallen._find(slot)
	t = Clock.usec() - t
	ok("WHERE", "afterwards on open ground behind the houses, and he is told", free and d >= 17.0 and d <= 41.0 and was_told("fallen_lies", {"name": hm.fallen.name_of(r)}), door < 2.5, "%.0f m from the hearth; the ground found in %d us" % [d, t])


func _run(s: float, hero_there: bool, each := Callable()) -> void:
	var enc := lv.combat_encounters
	for k in int(s / DT):
		enc.set_player_targets([{"slot": slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
		raid_tick(DT)
		if hero_there:
			lv.player_actor.global_position = fire + Vector3(3.0, 0.2, 3.0)
		if each.is_valid():
			each.call()
		if hm.raid.live.is_empty() and k > 40:
			break


func _stand() -> void:
	if lv.combat_encounters == null:
		lv.rebuild_combat_encounters(false)
	var enc := lv.combat_encounters
	var fit := hm.raid.stand.fit()
	hm.raid.clear()
	call_up()
	# he keeps away: nobody comes out
	far(45.0)
	_run(3.5, false)
	var alone := hm.raid.stand.own.size()
	ValleyHamletStand.planted = &"nobody_dares"
	hm.raid.clear()
	call_up()
	at_home()
	_run(3.5, true)
	var none := hm.raid.stand.own.size()
	ValleyHamletStand.planted = &""
	hm.raid.clear()
	call_up()
	var struck := {"n": 0, "hurt": 0}
	var hit := func(h: Dictionary) -> void:
		if String(h["target_id"]).begins_with("raid_"):
			struck["n"] = int(struck["n"]) + 1
		elif String(h["target_id"]).begins_with("stand_"):
			struck["hurt"] = int(struck["hurt"]) + 1
	enc.ally_hit.connect(hit)
	var most := {"out": 0, "dead": 0, "in": 0}
	_run(60.0, true, func() -> void:
		most["out"] = maxi(int(most["out"]), hm.raid.stand.own.size())
		for o: Dictionary in hm.raid.stand.own:
			var g: Dictionary = enc._targets_by_id.get(String(o["id"]), {})
			most["dead"] = int(most["dead"]) + (1 if not g.is_empty() and not bool(g["alive"]) else 0)
			most["in"] = maxi(int(most["in"]), 1 if String(o["state"]) != "out" else 0))
	enc.ally_hit.disconnect(hit)
	ok("STAND", "he stands by the hearth and the fit come out to him; alone they bar the door", fit.size() > 0 and int(most["out"]) == fit.size() and alone == 0, none > 0 or fit.is_empty(),
		"%d fit, %d out, %d without him; '%s'" % [fit.size(), most["out"], alone, ", ".join(fit.map(func(f: ValleyHamletPeople.Folk) -> String: return f.full_name))])
	ok("STAND", "and their blows land on the raiders", int(struck["n"]) > 0, fit.is_empty(), "%d on them, %d on the settlers, %d permille kept so far" % [struck["n"], struck["hurt"], int(hm.raid.live.get("kept", -1))])
	# one of them is beaten hard, by the raiders' own rule: he goes in, he does not die
	var dies := _beat_down(&"they_die")
	var lives := not _beat_down(&"")
	hm.raid.clear()
	var again := folk_names()
	ok("LIVE", "nobody dies of it, and afterwards they are themselves again", int(most["dead"]) == 0 and lives and hm.people.folk.all(func(f: ValleyHamletPeople.Folk) -> bool: return not f.fights) and again.size() == names.size() - 1
		and not enc.battle_rows_fn.is_valid() and enc._targets_by_id.keys().all(func(k: String) -> bool: return not k.begins_with("stand_")), not dies, "%d hurt went in" % most["in"])


## Thirty blows of a raider on one settler, by the rule they fight by. True when he is dead of them.
func _beat_down(fault: StringName) -> bool:
	var enc := lv.combat_encounters
	hm.raid.clear()
	(hm.state[slot] as Dictionary)["raid_tick"] = hm._now()
	call_up()
	at_home()
	_run(3.0, true)
	var own := hm.raid.stand.own
	var men: Array = hm.raid.live.get("men", [])
	if own.is_empty() or men.is_empty():
		return false
	var s: Dictionary = enc._targets_by_id[String(own[0]["id"])]
	var m: Dictionary = enc._targets_by_id[String((men[0] as Dictionary)["id"])]
	ValleyHamletStand.planted = fault
	for _k in 30:
		if not bool(s["alive"]):
			break
		var a: Vector3 = s["pos"]
		m["pos"] = a + Vector3(0.0, 0.0, -1.1)
		m["yaw"] = 0.0
		m["state"] = "active"
		m["battle_struck"] = false
		m["target_slot"] = int(s["row_slot"])
		hm.raid.stand._blow(enc, m, "b")
	ValleyHamletStand.planted = &""
	return not bool(s["alive"])


## Saved in the middle of it all, and read again.
func _saved() -> void:
	(hm.state[slot] as Dictionary)["raid_tick"] = hm._now()
	call_up()
	at_home()
	_run(3.0, true)
	var out := hm.raid.stand.own.size()
	var men := (hm.raid.live.get("men", []) as Array).size()
	var who := hm.fallen.name_of(_dead())
	var had := folk_names()
	hold_still(false)
	if not await round_trip():
		ok("SAVED", "save, title and Continue", false, false)
		return
	hm = ValleyHamlet.of(lv)
	hold_still(true)
	if lv.combat_encounters == null:
		lv.rebuild_combat_encounters(false)
	at_home()
	call_up()
	var r := _dead()
	var lies := not r.is_empty() and int(r["state"]) == ValleyHamletFallen.LYING and hm.fallen.name_of(r) == who
	var p := hm.fallen.at(slot, r) if lies else Vector3.INF
	var door := INF
	for b: Dictionary in hm.survey(slot)["houses"]:
		door = minf(door, Vector2(p.x, p.z).distance_to(b.get("door_out", Vector2.INF)))
	var now := folk_names()
	_run(3.5, true)
	ok("SAVED", "raiders, the dead one at the door and those who stand are all there again", lies and door < 2.5 and out > 0 and hm.raid.stand.own.size() == out and (hm.raid.live.get("men", []) as Array).size() == men and now.keys() == had.keys(),
		men == 0 or had.is_empty(), "%d raiders, %d settlers out, %d people; '%s' %.1f m from a door" % [men, out, now.size(), who, door])
	hm.raid.clear()
	hm.raid.forget(slot)


func _bury() -> void:
	var r := _dead()
	var who := hm.fallen.name_of(r)
	var p := hm.fallen.at(slot, r)
	hold_still(false)
	await stand(p + Vector3(-1.2, 0.0, 0.0))
	var ew := EarthWays.of(lv)
	var mine := lv.interact_candidates().filter(func(t: Dictionary) -> bool: return String(t.get("part", "")) == "fallen")
	if mine.is_empty():
		mine = ew.interact_candidates(lv, lv.player_actor.global_position, Vector3.FORWARD).filter(func(t: Dictionary) -> bool: return String(t["part"]) == "fallen")
	ok("BURY", "the key offers to see to him", mine.size() == 1 and String(mine[0]["words"]).contains(who), mine.is_empty(), str(mine.map(func(t: Dictionary) -> String: return String(t["words"]))))
	if mine.is_empty():
		return
	var ref: Dictionary = mine[0]
	var without := hm.fallen.card(lv, slot, ref)["choices"] as Array
	EarthWays.give_thing(lv, slot, "spade")
	var hole := ew.grave.hole(lv, hm.fallen.grave_at(p))
	var shallow := hm.fallen.lay(lv, slot, r)
	var early := int(r["state"]) != ValleyHamletFallen.LYING
	for _i in 4:
		if EarthWaysEarth.gone(lv, hole) >= EarthWaysGrave.DEEP:
			break
		hm.fallen.choose(lv, slot, ref, "dig")
	var open := EarthWaysEarth.gone(lv, hole)
	hm.fallen.choose(lv, slot, ref, "lay")
	await frames(60)
	ok("BURY", "with a spade he digs the grave, lays him in it, and it closes", not bool(without[0]["enabled"]) and shallow == EarthWays.word("dead_lay_shallow") and open >= EarthWaysGrave.DEEP and EarthWaysEarth.gone(lv, hole) < 0.05
		and int(r["state"]) == ValleyHamletFallen.BY_HIM, early, "%.2f open, then %.2f" % [open, EarthWaysEarth.gone(lv, hole)])
	hm.fallen.tick(2.0)
	var guard := hm.fallen.guard(slot, hole[0])
	ok("BURY", "no stray stroke opens it, and his household speaks of it", not bool(guard.get("ok", true)) and hm.fallen.thanks(slot, int(r["hid"])) != "", hm.fallen.guard(slot, hole[0] + Vector3i(40, 0, 0)).has("ok"))
	var had := folk_names()
	if not await round_trip():
		ok("SAVE", "save, title and Continue", false, false)
		return
	hm = ValleyHamlet.of(lv)
	var kept := _dead()
	var now := folk_names()
	ok("SAVE", "after save, title and Continue the grave and everybody's name are as they were", int(kept.get("state", 0)) == ValleyHamletFallen.BY_HIM and hm.fallen.name_of(kept) == who and now.keys() == had.keys(), kept.is_empty(),
		"%d people" % now.size())


func _others() -> void:
	# another of them, dead in a raid of last night (the row as ValleyHamletFallen.told writes it)
	hm.set_process(false)
	var r := _dead().duplicate()
	r.merge({"mi": int(r["mi"]) + 40, "state": ValleyHamletFallen.LYING, "said": 0, "x_cm": 0, "z_cm": 0, "tick": hm._now() - 360, "event": 5}, true)
	hm.fallen.of_slot(slot).append(r)
	hm.fallen.tick(2.0)
	var early := int(r["state"]) != ValleyHamletFallen.LYING
	r["tick"] = hm._now() - int(ValleyHamletFallen.num("others_min"))
	ValleyHamletFallen.planted = &"never_buried"
	hm.fallen.tick(2.0)
	var never := int(r["state"]) != ValleyHamletFallen.LYING
	ValleyHamletFallen.planted = &""
	hm.fallen.tick(2.0)
	var a := hm.fallen._ground(slot, _dead())
	var b := hm.fallen._ground(slot, r)
	ok("OTHERS", "whom he did not bury the others bury on the next day, in a grave of its own", not early and int(r["state"]) == ValleyHamletFallen.BY_OTHERS and was_told("fallen_by_others", {"name": hm.fallen.name_of(r)}) and a.distance_to(b) >= 3.5, never,
		"%.1f m from the first" % a.distance_to(b))
	hm.set_process(true)
