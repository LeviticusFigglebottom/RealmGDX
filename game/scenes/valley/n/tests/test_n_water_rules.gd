extends SceneTree
## Lane N water: the rules behind the e2e test, fast (docs/cloud/n/reach/water.md).
##   OARS     ValleyWater.oars_for: forward pulls both oars alike, steering pulls one harder toward the turn, back backs
##            water, nothing is nothing
##   BOATS    RowboatSim.place_boat / remove_boat: a bank stop takes the way off; an occupied boat cannot be removed
##   GEAR     MountGear: every slot has a free stock piece; a set's stats stay in their bounds; mail barding is slower
##            and dearer in stamina; only the war saddle fights; the fall rule is force against seat, no draw
##   SAVE     ValleyWaterSave: a good record round-trips; planted faults (a non-number boat id, a non-list of gear, a
##            wrong schema) are refused by from_dict and nothing is kept
##   COAST    CoastalVoyage: the day's wind is the same for the same day; a leg into the wind is beaten up in tacks and
##            takes longer than a reach; pressing on is faster than steady and strains the hull only in a gale; a route
##            sailed back reverses its legs; a harbour offers its routes with each helm's time
##   SADDLE   in the valley (LivingValley spawned directly): in Bramble's riding saddle the attack is refused as before
##            and a heavy blow does not throw the rider; in a war saddle a heavy blow throws him beside her, his health
##            never below 1, a light one does not
##   THANK    who was had out by Osric Wade can say so to him
##   CHOKE    without breath the water takes health; at none left a defeat (down, not dead), a rescue and its bounded price
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_water_rules.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	print("== lane N water: rules ==")
	_oars()
	_boats()
	_gear()
	_save()
	_coast()
	await _valley()
	print("N_WATER_RULES_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _oars() -> void:
	var fwd := ValleyWater.oars_for(Vector3(0, 0, 1), 0.0)
	_ok("OARS", "forward pulls both oars alike", is_equal_approx(fwd[0], 1.0) and is_equal_approx(fwd[1], 1.0), str(fwd))
	var right := ValleyWater.oars_for(Vector3(1, 0, 1).normalized(), 0.0)
	_ok("OARS", "steering toward +yaw pulls the left oar harder", right[0] > right[1], str(right))
	var left := ValleyWater.oars_for(Vector3(-1, 0, 1).normalized(), 0.0)
	_ok("OARS", "steering toward -yaw pulls the right oar harder", left[1] > left[0], str(left))
	var back := ValleyWater.oars_for(Vector3(0, 0, -1), 0.0)
	_ok("OARS", "back backs water", back[0] < 0.0 and back[1] < 0.0, str(back))
	var none := ValleyWater.oars_for(Vector3.ZERO, 0.3)
	_ok("OARS", "no key, no stroke", none[0] == 0.0 and none[1] == 0.0)
	# The sim agrees: left over right turns her to +yaw.
	var rb := RowboatSim.new()
	rb.spawn_boat(1, 0, Vector3.ZERO, 0.0)
	rb.board_boat(1, 0, &"rower")
	var wq := func(_p: Vector3) -> float: return 0.5
	for _i in 30:
		rb.step_boat(1, 0.1, right[0], right[1], null, Vector2.ZERO, wq)
	_ok("OARS", "RowboatSim turns her toward the steer", float(rb.state_of_boat(1)["yaw"]) > 0.05, str(rb.state_of_boat(1)["yaw"]))


func _boats() -> void:
	var rb := RowboatSim.new()
	rb.spawn_boat(3, 0, Vector3(1, 0, 1), 0.0)
	var wq := func(_p: Vector3) -> float: return 0.5
	rb.board_boat(3, 0, &"rower")
	for _i in 10:
		rb.step_boat(3, 0.1, 1.0, 1.0, null, Vector2.ZERO, wq)
	var moving := (rb.state_of_boat(3)["vel"] as Vector3).length() > 0.1
	rb.place_boat(3, Vector3(2, 0, 2), 1.0)
	var st := rb.state_of_boat(3)
	_ok("BOATS", "place_boat sets her there with the way off", moving and (st["pos"] as Vector3).is_equal_approx(Vector3(2, 0, 2)) and (st["vel"] as Vector3) == Vector3.ZERO and is_equal_approx(float(st["yaw"]), 1.0))
	var r1 := rb.remove_boat(3)
	rb.disembark_boat(3, 0)
	var r2 := rb.remove_boat(3)
	_ok("BOATS", "an occupied boat cannot be removed; an empty one can", not bool(r1["ok"]) and bool(r2["ok"]) and not rb.has_boat(3))


func _gear() -> void:
	var ok := true
	for s: Variant in MountGear.slots():
		ok = ok and MountGear.stock(String(s)) != "" and int(MountGear.item(MountGear.stock(String(s))).get("price_cp", -1)) == 0
	_ok("GEAR", "every gear slot has a free stock piece", ok)
	var stock := MountGear.stats({})
	var mail := MountGear.stats({"barding": "mail_barding"})
	_ok("GEAR", "the stock set is neutral and cannot fight", is_equal_approx(float(stock["speed"]), 1.0) and is_equal_approx(float(stock["drain"]), 1.0) and not bool(stock["saddle_combat"]))
	_ok("GEAR", "mail barding is slower and dearer in stamina, and wards", float(mail["speed"]) < 1.0 and float(mail["drain"]) > 1.0 and float(mail["ward"]) > 0.0, str(mail))
	var war := MountGear.stats({"saddle": "war_saddle", "bridle": "curb_bridle"})
	_ok("GEAR", "the war saddle fights and seats better; the curb bridle turns tighter", bool(war["saddle_combat"]) and float(war["seat"]) > 0.0 and float(war["turn"]) > 1.0)
	var bounded := true
	for id: Variant in MountGear.items().keys():
		var st := MountGear.stats({String(MountGear.item(String(id))["slot"]): String(id)})
		bounded = bounded and float(st["speed"]) >= 0.6 and float(st["speed"]) <= 1.2 and float(st["ward"]) <= 0.6
	_ok("GEAR", "every piece's stats stay in their bounds", bounded)
	var bad := MountGear.full_set({"saddle": "mail_barding"})
	_ok("GEAR", "a piece in the wrong slot falls back to the stock piece", String(bad["saddle"]) == "riding_saddle", str(bad))
	var light := MountGear.fall_check({"saddle": "war_saddle"}, 12.0, false)
	var heavy := MountGear.fall_check({"saddle": "war_saddle"}, 30.0, true)
	var again := MountGear.fall_check({"saddle": "war_saddle"}, 30.0, true)
	var warded := MountGear.fall_check({"saddle": "war_saddle", "barding": "mail_barding"}, 30.0, false)
	_ok("GEAR", "a light blow keeps him up, a heavy one throws him, the same every time", not bool(light["thrown"]) and bool(heavy["thrown"]) and heavy == again, "%s %s" % [str(light), str(heavy)])
	_ok("GEAR", "barding's ward takes force off a blow", float(warded["force"]) < 30.0, str(warded))


func _save() -> void:
	var a := ValleyWaterSave.Adapter.new()
	var good := ValleyWaterSave.make_slot({"boat_id": 2, "deposit_cp": 20}, {"owned": ["war_saddle"], "fitted": {"saddle": "war_saddle"}})
	var r := a.from_dict(0, good)
	_ok("SAVE", "a good record is read and staged", bool(r["ok"]) and (a.take_restored(0, "hire") as Dictionary)["boat_id"] == 2 and (a.take_restored(0, "gear") as Dictionary)["owned"] == ["war_saddle"])
	_ok("SAVE", "once both readers took it, nothing is left staged", a.take_restored(0, "hire") == null)
	# Planted faults: each must be refused.
	var faults := [
		ValleyWaterSave.make_slot({"boat_id": "two", "deposit_cp": 20}, {}),
		ValleyWaterSave.make_slot({}, {"owned": "war_saddle"}),
		ValleyWaterSave.make_slot({"boat_id": 2, "deposit_cp": -5}, {}),
		{"schema_version": 2, "hire": {}, "gear": {}},
	]
	var caught := 0
	for f: Variant in faults:
		var b := ValleyWaterSave.Adapter.new()
		var rr := b.from_dict(1, f)
		if not bool(rr["ok"]) and b.take_restored(1, "hire") == null:
			caught += 1
	_ok("SAVE", "planted faults are refused and nothing is kept (%d/%d)" % [caught, faults.size()], caught == faults.size())


func _coast() -> void:
	var w1 := CoastalVoyage.wind_of_day(1, 12)
	var w2 := CoastalVoyage.wind_of_day(1, 12)
	_ok("COAST", "the same day gives the same wind", w1 == w2 and float(w1["kts"]) >= 6.0 and float(w1["kts"]) <= 26.0, str(w1))
	# One leg east (saltmouth_gullhaven's first, 90 deg): a reach with a north wind, into the wind with an east wind.
	var reach := CoastalVoyage.sail("saltmouth_gullhaven", "saltmouth", "brisk", 1, 1, {"from_deg": 0.0, "kts": 14.0})
	var beat := CoastalVoyage.sail("saltmouth_gullhaven", "saltmouth", "brisk", 1, 1, {"from_deg": 90.0, "kts": 14.0})
	_ok("COAST", "a reach arrives", bool(reach["ok"]) and bool(reach["arrived"]) and float(reach["hours"]) > 0.0, "%.2f h" % float(reach["hours"]))
	var leg_b: Dictionary = (beat["legs"] as Array)[0]
	_ok("COAST", "a leg into the wind is beaten up in tacks and takes longer", String(leg_b["point_of_sail"]) == "beating" and int(leg_b["tacks"]) > 0
		and float(leg_b["hours"]) > float(((reach["legs"] as Array)[0] as Dictionary)["hours"]), "%s vs %s" % [str(leg_b), str((reach["legs"] as Array)[0])])
	var steady := CoastalVoyage.sail("saltmouth_gullhaven", "saltmouth", "steady", 1, 1, {"from_deg": 0.0, "kts": 24.0})
	var press := CoastalVoyage.sail("saltmouth_gullhaven", "saltmouth", "press", 1, 1, {"from_deg": 0.0, "kts": 24.0})
	_ok("COAST", "pressing on is faster than sailing steady", float(press["hours"]) < float(steady["hours"]), "%.2f vs %.2f" % [float(press["hours"]), float(steady["hours"])])
	_ok("COAST", "in a gale pressing on strains the hull, steady does not; a repair, never a sinking", bool(press["gale"]) and float(press["strain"]) > 0.0
		and float(steady["strain"]) == 0.0 and int(press["repair_cp"]) > 0 and bool(press["arrived"]))
	var calm_press := CoastalVoyage.sail("saltmouth_gullhaven", "saltmouth", "press", 1, 1, {"from_deg": 0.0, "kts": 10.0})
	_ok("COAST", "out of a gale pressing on costs nothing", not bool(calm_press["gale"]) and float(calm_press["strain"]) == 0.0)
	var back := CoastalVoyage.legs_for("saltmouth_gullhaven", "gullhaven")
	_ok("COAST", "sailed back, the legs run in reverse with their bearings turned about", back.size() == 2 and is_equal_approx(float(back[0][0]), 225.0) and is_equal_approx(float(back[1][0]), 270.0), str(back))
	var offers := CoastalVoyage.offers("saltmouth", 1, 3)
	var to: Array = offers.map(func(o: Dictionary) -> String: return String(o["to"]))
	_ok("COAST", "Saltmouth's harbour offers its two passages with each helm's time", offers.size() == 2 and to.has("gullhaven") and to.has("cragport")
		and (offers[0]["helm"] as Dictionary).has("press") and float(((offers[0]["helm"] as Dictionary)["steady"] as Dictionary)["hours"]) > 0.0, str(to))
	_ok("COAST", "an unknown helm or a route from elsewhere is refused", not bool(CoastalVoyage.sail("saltmouth_gullhaven", "saltmouth", "row", 1, 1)["ok"])
		and not bool(CoastalVoyage.sail("gullhaven_cragport", "saltmouth", "steady", 1, 1)["ok"]))


func _valley() -> void:
	var base := OS.get_user_data_dir().path_join("n_water_rules_%d" % OS.get_process_id())
	var sc: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	sc.autosave_root = base.path_join("saves")
	sc.prefs_dir = base.path_join("prefs")
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(4)
	var t := 0
	while not sc._ready_done and t < 4000:
		await process_frame
		t += 1
	sc.ai_director.set_hour(10.0)
	await _frames(4)
	var slot := sc.local_slot
	var vm := ValleyMounts.of(sc)
	var vs := ValleySaddle.find(sc)
	var vw := ValleyWater.of(sc)
	_ok("SADDLE", "the valley builds the water and the saddle", vs != null and vw.world != null)
	vm.grant_horse(slot, "bramble", "earned")
	vm.saddle_horse(slot)
	var hb := vm.body(slot)
	var a := sc.player_actor
	sc.world.teleport_player(a, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _frames(20)
	var m := vm.mount(slot)
	# He gets on with his feet (motion, GettingOn): a stroke or a blow before he sits lets him off again, as test_getting_on asks for. So he is
	# waited for in ticks of the body, not in pictures: twenty pictures were enough on one build and not on another.
	var ticks := 0
	while ticks < 900 and (ticks < 5 or a.anim.getting_on != null):
		await physics_frame
		ticks += 1
	_ok("SADDLE", "mounted for the trial, and he sits", bool(m["ok"]) and vm.is_mounted(slot) and a.anim.getting_on == null, "%s after %d ticks" % [str(m), ticks])
	var n0 := vm.combat_refusals
	a.command(&"attack_press", {"dir": &"auto"})
	await _frames(4)
	_ok("SADDLE", "in the riding saddle the attack is refused as before", vm.combat_refusals == n0 + 1 and vs.strikes == 0 and vm.last_toast == MountData.prompt("fight"))
	a.hit_taken.emit({"damage": 30.0, "heavy": true})
	await _frames(2)
	_ok("SADDLE", "in the riding saddle a heavy blow does not throw him (today's rule)", vm.is_mounted(slot) and vs.falls == 0)
	vs.owned[slot] = ["war_saddle"]
	vs.fit(slot, "war_saddle")
	a.hit_taken.emit({"damage": 10.0, "heavy": false})
	await _frames(2)
	_ok("SADDLE", "in a war saddle a light blow keeps him up", vm.is_mounted(slot) and vs.falls == 0, str(vs.last_fall))
	a.vitals.hp = 6.0
	a.hit_taken.emit({"damage": 30.0, "heavy": true})
	await _frames(4)
	_ok("SADDLE", "a heavy blow throws him beside her, health never below 1", not vm.is_mounted(slot) and vs.falls == 1 and a.vitals.hp >= 1.0 and not a.is_riding()
		and a.global_position.distance_to(hb.global_position) < 4.0, "hp %.1f %s" % [a.vitals.hp, str(vs.last_fall)])
	# CHOKE: without breath the water takes his health; at none left it has beaten him, a defeat with rescue and price
	# (lead's order 2026-12-23: "nobody drowns" gives way). Without permadeath he is down, not dead.
	a.vitals.hp = 40.0
	vw._choke(slot, a, 1.0, 14.0)
	_ok("CHOKE", "a second without breath costs health and does not yet beat him", a.vitals.hp < 40.0 and a.vitals.hp > 0.0 and not a.is_down() and vw.drowned.is_empty(), "hp %.1f" % a.vitals.hp)
	a.vitals.hp = 3.0
	vw._choke(slot, a, 1.0, 14.0)
	_ok("CHOKE", "at no health left the water has beaten him: down, not dead", a.is_down() and not a.dead and vw.drowned.has(slot))
	# what it costs him is what any other fall costs: the same plan, in other words, and on dry land
	var at: Vector3 = vw.drowned[slot]
	for how: StringName in [&"rescued", &"robbed", &"left"]:
		var own := {"outcome": how, "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 40 if how == &"robbed" else 0, "wound": &"minor", "wound_chance": 0.4, "text": "x", "wound_text": "A wound from the fight still aches."}
		vw.drowned[slot] = at
		var plan := ValleyWater.rescue(sc, own)
		var same := true
		for k: String in ["outcome", "hours", "hp", "coin_taken", "wound", "wound_chance"]:
			same = same and plan.get(k) == own[k]
		var lies: Variant = plan.get("wake_at")
		_ok("CHOKE", "%s: hours, health, wound and purse as after any other fall, told in the water's words" % how, same and String(plan["text"]) != "x" and not String(plan["text"]).contains("{") and not String(plan["wound_text"]).contains("fight"), str(plan))
		_ok("CHOKE", "%s: he does not wake in the water" % how, (lies == null and how == &"rescued") or (lies is Vector3 and sc.world.query_water_y(lies as Vector3) < (lies as Vector3).y), str(lies))
		_ok("CHOKE", "%s: told once, the next fall is its own" % how, ValleyWater.rescue(sc, own) == own)
	# THANK: had out by Osric Wade he is met with that and can thank him, once; the day after tomorrow it is over
	sc.session.journey.erase("wade_saved")
	var has := func() -> bool: return vw.card_choices(slot).any(func(c: Dictionary) -> bool: return String(c["id"]) == "thank")
	var none: bool = has.call()
	sc.session.journey["wade_saved"] = {str(slot): {"day": vw._day(), "thanked": false, "told": {}}, "9": {"day": vw._day(), "thanked": false, "told": {}}}
	var there: bool = has.call()
	var says := String(vw.choose(slot, "thank").get("line", ""))
	_ok("THANK", "a row to thank him on the day he had him out, gone once it is said", not none and there and says != "" and not bool(has.call()), says)
	_ok("THANK", "each player's rescue is their own: another's thanks are still owed", vw._to_thank(9) and not vw._to_thank(slot) and vw.saved_row(7).is_empty())
	# five neighbours asked the same day: at least three have heard, no two in the same words, nobody twice. Planted: one alone has heard (as it was)
	var five := func(s9: int) -> Array: return ["a", "b", "c", "d", "e"].map(func(k: String) -> String: return ValleyWater.heard_line(sc, s9, k)).filter(func(t9: String) -> bool: return t9 != "")
	var heard: Array = five.call(slot)
	var uniq := {}
	for t8: String in heard:
		uniq[t8] = true
	_ok("THANK", "of five neighbours asked the same day at least three speak of it, each in other words", heard.size() >= 3 and uniq.size() == heard.size() and (five.call(slot) as Array).is_empty(), str(heard))
	ValleyWater.planted = "one_told"
	_ok("THANK", "planted: one neighbour alone has heard, and the row above finds it", (five.call(9) as Array).size() == 1)
	ValleyWater.planted = ""
	var kept: Dictionary = JSON.parse_string(JSON.stringify(sc.session.journey["wade_saved"]))
	sc.session.journey["wade_saved"] = kept
	_ok("THANK", "through a save: nobody says it again, and he has thanked him", ValleyWater.heard_line(sc, slot, "a") == "" and not vw._to_thank(slot) and vw._to_thank(9))
	sc.session.journey["wade_saved"] = {"day": vw._day(), "thanked": true, "told": true}
	_ok("THANK", "a journey saved when it was one row for all is read", not vw.saved_row(slot).is_empty() and not vw._to_thank(slot) and ValleyWater.heard_line(sc, slot, "b") != "")
	sc.session.journey["wade_saved"] = {str(slot): {"day": vw._day() - 2, "thanked": false, "told": {}}}
	_ok("THANK", "planted: two days later it is no news any more", not bool(has.call()) and ValleyWater.heard_line(sc, slot, "z") == "")
	sc.session.journey.erase("wade_saved")
	# EDGE: told by the picture's edge and his breath; a line only the first time
	_ok("EDGE", "nothing in the shallows, more with less air, and closing as he goes under", ValleyWater.edge_of(false, false, 100.0, 0.1, 0.0) == 0.0 and ValleyWater.edge_of(true, false, 100.0, 1.0, 0.0) == 0.0
		and ValleyWater.edge_of(true, false, 100.0, 0.05, 0.0) > 0.2 and ValleyWater.edge_of(true, true, 10.0, 1.0, 0.0) > ValleyWater.edge_of(true, true, 35.0, 1.0, 0.0)
		and ValleyWater.edge_of(true, true, 0.0, 0.0, 0.1) < ValleyWater.edge_of(true, false, 14.0, 0.0, 0.8) and is_equal_approx(ValleyWater.edge_of(true, true, 0.0, 0.0, 1.0), 1.0))
	sc.session.journey.erase("water_told")
	vw.last_toast = ""
	vw._warn(slot, "tired", ValleyWater.prompt("tired"))
	var first := vw.last_toast
	vw.last_toast = ""
	vw._warn(slot, "tired", ValleyWater.prompt("tired"))
	_ok("EDGE", "a line the first time in his journey, and not again", first == ValleyWater.prompt("tired") and first != "" and vw.last_toast == "" and (sc.session.journey["water_told"] as Dictionary).size() == 1, first)
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(6)
