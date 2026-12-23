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
##   GASP     the drowning rule: a gasp at 3 health leaves 1, never 0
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
	await _frames(20)
	_ok("SADDLE", "mounted for the trial", bool(m["ok"]) and vm.is_mounted(slot), str(m))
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
	# DROWN: without breath his health runs out in drown_s seconds; then he is downed, not dead.
	a.vitals.hp = a.vitals.max_hp
	for i in 10:
		vw._drown(a, 0.2)
	_ok("DROWN", "half the time spent he is still up, about half his health gone", not a.is_down() and absf(a.vitals.hp / a.vitals.max_hp - 0.5) < 0.06, "%.1f" % a.vitals.hp)
	for i in 14:
		vw._drown(a, 0.2)
	_ok("DROWN", "then the water has him: downed, not dead", a.is_down() and not a.dead)
	var bank := vw.nearest_bank(Vector3(-82.0, 0.0, 34.0))
	_ok("DROWN", "there is a dry bank to wake on", bank.is_finite() and vw._dry_walkable(Vector2(bank.x, bank.z)), str(bank))
	var worst := INF
	for at: Vector3 in [Vector3(-82.0, 0.0, 34.0), Vector3(-82.0, 0.0, 20.0), Vector3(-86.0, 0.0, 50.0)]:
		var b := vw.nearest_bank(at)
		for k in 8:
			var q := Vector2(b.x, b.z) + Vector2.from_angle(TAU * float(k) / 8.0) * 1.0
			var gy := vw.world.ground_y_at(q.x, q.y)
			var wy := vw.world.query_water_y(Vector3(q.x, gy, q.y))
			worst = minf(worst, gy - wy if is_finite(wy) else INF)
	_ok("DROWN", "and dry a metre all round it, from three places in the river", worst > 0.0, "the lowest %.2f m over the water" % worst)
	for kind: StringName in [&"rescued", &"robbed", &"left", &"captured"]:
		var told: Dictionary = (load("res://scenes/valley/valley_defeat.gd") as GDScript).call(&"by_water", {"outcome": kind, "hours": 10, "hp": 0.3, "coin_taken": 50, "text": "x"}, 100)
		_ok("DROWN", "%s by the water has its price and its words" % kind, String(told.text) != "x" and int(told.coin_taken) <= 50 and StringName(told.outcome) != &"captured", str(told))
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(6)
